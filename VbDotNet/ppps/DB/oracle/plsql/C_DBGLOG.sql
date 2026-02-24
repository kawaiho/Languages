CREATE OR REPLACE PROCEDURE C_DBGLOG(
  p_ccn       IN  VARCHAR2,
  p_filename  IN  VARCHAR2,
  p_msg_text  IN  VARCHAR2)
IS
  v_log_dir             VARCHAR2(80);
  v_file_type           UTL_FILE.file_type;
  v_buffer              VARCHAR2(1024);
BEGIN
  v_buffer := TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF6');
  IF RTRIM(p_msg_text, ' ') IS NOT NULL THEN
    v_buffer := v_buffer || '  ' || p_msg_text;
  END IF;
  BEGIN
    SELECT x.characters_long1 || '/' || p_ccn
      INTO v_log_dir
      FROM c_x107d x
     WHERE x.ccn       = p_ccn
       AND x.mas_loc   = 'ALL'
       AND x.code_key1 = 'LOG_PATH'
       AND x.code_key2 = '01';
  EXCEPTION
    WHEN OTHERS THEN
      v_log_dir := '/tmp';
  END;
  v_file_type.id := NULL;
  v_file_type := UTL_FILE.fopen(v_log_dir, p_filename, 'A');
  UTL_FILE.put_line(v_file_type, v_buffer);
  UTL_FILE.fclose(v_file_type);
EXCEPTION
  WHEN OTHERS THEN
    IF v_file_type.id IS NOT NULL THEN
      UTL_FILE.fclose(v_file_type);
    END IF;
END;
/

