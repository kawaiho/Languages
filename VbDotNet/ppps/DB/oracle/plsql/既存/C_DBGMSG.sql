CREATE OR REPLACE PROCEDURE C_DBGMSG(
  p_msg1  IN  VARCHAR2 DEFAULT NULL,
  p_msg2  IN  VARCHAR2 DEFAULT NULL)
IS
  v_file_type           UTL_FILE.file_type;
  v_buffer              VARCHAR2(1024);
BEGIN
  v_file_type :=
    UTL_FILE.fopen(
      'UTL_FILE_DIR',
      TO_CHAR(SYSDATE, 'YYYYMMDD') || '.log',
      'A');
  v_buffer := TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS');
  IF RTRIM(p_msg1, ' ') IS NOT NULL THEN
    v_buffer := v_buffer || '  ' || p_msg1 || ':';
    IF RTRIM(p_msg2, ' ') IS NOT NULL THEN
      v_buffer := v_buffer || p_msg2 || ':';
    END IF;
  END IF;
  UTL_FILE.put_line(v_file_type, v_buffer);
  UTL_FILE.fclose(v_file_type);
END;
/
