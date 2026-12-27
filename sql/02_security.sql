-- Password rules for people
create profile school_people limit
  failed_login_attempts 5
  password_lock_time    1/24
  password_life_time    180
  password_reuse_max    5
  password_reuse_time   365
  idle_time             30;

-- Rights are given to roles, never directly to users
create role school_reader;
create role school_editor;
grant create session to school_reader;
grant school_reader to school_editor;

-- The owner holds the tables. Nobody logs in with it.
create user school_owner no authentication
  default tablespace school_data
  quota unlimited on school_data
  quota unlimited on school_index;

create user school_teacher identified by "LabOnly_Teacher1"
  default tablespace school_data profile school_people;
create user school_secretary identified by "LabOnly_Secretary1"
  default tablespace school_data profile school_people;

grant school_reader to school_teacher;
grant school_editor to school_secretary;
