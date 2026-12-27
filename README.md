# Oracle DBA lab

The daily work of an Oracle administrator on a small school database: storage, access rights, health checks, backups, and recovery after losing a file.

The main part is the **recovery drill**. It adds a row after the backup, deletes a data file on purpose, and brings everything back with RMAN:

```
Students before: 201
Deleted /opt/oracle/oradata/FREE/FREEPDB1/school_data01.dbf
The database no longer opens. Recovering...
Students after:  201 (recovered in 18 seconds)
Nothing was lost.
```

## Run it

You need Docker and about 10 GB of disk.

```bash
docker compose up -d    # wait until 'docker logs dba-lab' says DATABASE IS READY TO USE
./lab.sh setup          # tablespaces, roles, users and tables
./lab.sh check          # test the access rights
./lab.sh health         # daily health report
./lab.sh backup         # RMAN backup, then a check that it can be read
./lab.sh drill          # lose a file and recover it
./lab.sh remove         # clean up
```

`backup` takes a few minutes. The first time, it restarts the database once to turn on ARCHIVELOG mode.

**Use it only on the lab container.** The drill really deletes a data file.

## Choices

- **Storage:** data and indexes have their own tablespaces, each with a maximum size, so a runaway table can't fill the disk.
- **Access:** rights go to roles, never to users. The account that owns the tables has no password, so nobody can log in with it.
- **Tests:** `check` also tries what must be refused, such as a teacher changing marks.
- **Recovery:** a backup is only useful if it restores, so the drill compares the data before and after.

The passwords in this repository are for the local lab only. Tested on Oracle Free 23.26.
