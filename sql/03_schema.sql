create table school_owner.students (
  student_id number generated always as identity
             constraint students_pk primary key using index tablespace school_index,
  full_name  varchar2(80) not null,
  enrolled   date default trunc(sysdate) not null
) tablespace school_data;

create table school_owner.results (
  student_id number not null constraint results_student_fk references school_owner.students,
  subject    varchar2(40) not null,
  mark       number(4,2) not null constraint results_mark_ck check (mark between 0 and 20),
  constraint results_pk primary key (student_id, subject) using index tablespace school_index
) tablespace school_data;

insert into school_owner.students (full_name)
select 'Student ' || level from dual connect by level <= 200;
insert into school_owner.results
select student_id, 'Databases', mod(student_id * 7, 21) from school_owner.students;
commit;

grant select on school_owner.students to school_reader;
grant select on school_owner.results  to school_reader;
grant insert, update on school_owner.students to school_editor;
grant insert, update on school_owner.results  to school_editor;
