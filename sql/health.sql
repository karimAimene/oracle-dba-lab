-- Daily health report. Only reads.
set pagesize 100 linesize 130 feedback off trimspool on
column tablespace_name format a18
column owner format a16
column object_name format a30
column username format a20
column account_status format a20
column profile format a16

prompt
prompt === Tablespaces (percentage of the maximum size)
select tablespace_name, round(used_space * (select value from v$parameter where name = 'db_block_size') / 1048576) as used_mb,
       round(tablespace_size * (select value from v$parameter where name = 'db_block_size') / 1048576) as max_mb, round(used_percent, 1) as used_percent,
       case when used_percent > 85 then 'CHECK' else 'ok' end as state
from dba_tablespace_usage_metrics order by used_percent desc;

prompt
prompt === Invalid objects (none is good)
select owner, object_type, object_name from dba_objects where status = 'INVALID' order by 1, 2, 3;

prompt
prompt === Accounts of the school
select username, account_status, expiry_date, profile
from dba_users where username like 'SCHOOL%' order by 1;

prompt
prompt === Sessions waiting on a lock (none is good)
select sid, serial#, username, blocking_session, seconds_in_wait
from v$session where blocking_session is not null;
