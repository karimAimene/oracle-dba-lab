#!/usr/bin/env bash
# Usage: ./lab.sh setup     create tablespaces, roles, users and tables
#        ./lab.sh check     test that every account can do its job and nothing more
#        ./lab.sh health    show the daily health report
#        ./lab.sh backup    back up with RMAN, then check the backup can be read
#        ./lab.sh drill     delete a data file on purpose, then recover it from the backup
#        ./lab.sh remove    remove everything the lab created
set -euo pipefail
cd "$(dirname "$0")"
container=${ORACLE_CONTAINER:-dba-lab}
datafile=/opt/oracle/oradata/FREE/FREEPDB1/school_data01.dbf
stop_on_error=$'whenever sqlerror exit failure\nwhenever oserror exit failure\n'

root() { { echo "$stop_on_error"; cat; } | docker exec -i "$container" sqlplus -s -L / as sysdba; }
pdb()  { { echo "$stop_on_error"; cat; } | docker exec -i -e ORACLE_PDB_SID=FREEPDB1 "$container" sqlplus -s -L / as sysdba; }
as()   { docker exec -i "$container" sqlplus -s -L "$1@//localhost/FREEPDB1"; }
rman() { docker exec -i "$container" rman target /; }
value() { { echo "set heading off feedback off pagesize 0"; cat; } | "$@" | tr -d '[:space:]'; }

expect() { # description, account, statement, text the answer must contain
  local answer
  answer=$( { echo "set feedback on"; echo "$3;"; echo "rollback;"; } | as "$2" 2>&1 || true)
  if grep -q -- "$4" <<< "$answer"; then echo "ok      $1"; else echo "FAILED  $1"; echo "$answer"; failed=1; fi
}

case ${1:-} in
setup)
  for f in 01_tablespaces 02_security 03_schema; do pdb < "sql/$f.sql" > /dev/null || { echo "$f.sql failed. Try ./lab.sh remove, then setup again." >&2; exit 1; }; echo "done: $f"; done
  ;;
check)
  failed=0
  teacher=school_teacher/LabOnly_Teacher1 secretary=school_secretary/LabOnly_Secretary1
  expect "teacher can read results"            "$teacher"   "select count(*) from school_owner.results" "1 row selected"
  expect "teacher cannot change results"       "$teacher"   "update school_owner.results set mark = 20" "ORA-"
  expect "secretary can add a student"         "$secretary" "insert into school_owner.students (full_name) values ('New')" "1 row created"
  expect "secretary cannot delete students"    "$secretary" "delete from school_owner.students" "ORA-"
  expect "secretary cannot create tables"      "$secretary" "create table t (a number)" "ORA-"
  expect "a mark above 20 is refused"          "$secretary" "insert into school_owner.results values (1, 'Linux', 21)" "ORA-02290"
  expect "nobody can log in as the owner"      "school_owner/anything" "select 1 from dual" "ORA-"
  exit "$failed"
  ;;
health)
  pdb < sql/health.sql
  ;;
backup)
  if [[ $(value root <<< 'select log_mode from v$database;') != ARCHIVELOG ]]; then
    echo "Turning on ARCHIVELOG mode (the database restarts once)..."
    docker exec "$container" mkdir -p /opt/oracle/oradata/backup
    root > /dev/null <<'SQL'
alter system set db_recovery_file_dest_size = 10g;
alter system set db_recovery_file_dest = '/opt/oracle/oradata/backup';
shutdown immediate
startup mount
alter database archivelog;
alter database open;
SQL
  fi
  rman <<'RMAN'
configure retention policy to redundancy 2;
configure controlfile autobackup on;
backup as compressed backupset database plus archivelog delete input;
delete noprompt obsolete;
restore database validate;
RMAN
  ;;
drill)
  [[ $(value root <<< "select count(*) from v\$backup_datafile b join v\$datafile d on d.file# = b.file# and d.creation_change# = b.creation_change# where d.name = '$datafile';") -gt 0 ]] ||
    { echo "There is no backup of this file yet. Run ./lab.sh backup first." >&2; exit 2; }
  count='select count(*) from school_owner.students;'
  # Added after the backup, so it only comes back if the archived redo is applied too
  pdb > /dev/null <<< "insert into school_owner.students (full_name) values ('Added after the backup');
commit;"
  before=$(value pdb <<< "$count")
  echo "Students before: $before"
  pdb > /dev/null <<< 'alter pluggable database close immediate;'
  docker exec "$container" rm "$datafile"
  echo "Deleted $datafile"
  if pdb > /dev/null 2>&1 <<< 'alter pluggable database open;'; then echo "The database opened without its file?" >&2; exit 1; fi
  echo "The database no longer opens. Recovering..."
  start=$SECONDS
  rman > /tmp/drill.log <<'RMAN' || { cat /tmp/drill.log; exit 1; }
restore pluggable database freepdb1;
recover pluggable database freepdb1;
alter pluggable database freepdb1 open;
RMAN
  after=$(value pdb <<< "$count")
  echo "Students after:  $after (recovered in $((SECONDS - start)) seconds)"
  [[ $before == "$after" ]] || { echo "FAILED: data was lost" >&2; exit 1; }
  echo "Nothing was lost."
  ;;
remove)
  pdb < sql/remove.sql
  echo "Removed."
  ;;
*)
  sed -n '2,7s/^# //p' "$0"; exit 2
  ;;
esac
