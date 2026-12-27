-- Data and indexes in separate tablespaces, each with a size limit so neither can fill the disk
create tablespace school_data
  datafile '/opt/oracle/oradata/FREE/FREEPDB1/school_data01.dbf'
  size 50m autoextend on next 10m maxsize 500m;

create tablespace school_index
  datafile '/opt/oracle/oradata/FREE/FREEPDB1/school_index01.dbf'
  size 20m autoextend on next 10m maxsize 200m;
