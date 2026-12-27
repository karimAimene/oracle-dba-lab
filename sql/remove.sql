-- Removes everything the lab created, and nothing else
set serveroutput on feedback off
declare
  procedure try(command varchar2) is
  begin
    execute immediate command;
  exception
    when others then -- already gone: user, tablespace, role, profile
      if sqlcode not in (-1918, -959, -1919, -2380) then raise; end if;
  end;
begin
  try('drop user school_teacher cascade');
  try('drop user school_secretary cascade');
  try('drop user school_owner cascade');
  try('drop role school_editor');
  try('drop role school_reader');
  try('drop profile school_people cascade');
  try('drop tablespace school_index including contents and datafiles');
  try('drop tablespace school_data including contents and datafiles');
end;
/
