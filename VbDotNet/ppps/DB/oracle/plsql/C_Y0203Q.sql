CREATE OR REPLACE PROCEDURE GLOVIA.C_Y0203Q /* (引数, 引数...) */ IS
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 標準原価積上情報初期設定起動
  概要   : 標準原価積上情報初期設定に必要なパラメタを設定し、起動する。
  名前   : C_Y0203Q
  履歴   :
    2014-07-30  FW)ISHIGURO  新規作成  V1.001
*******************************************************************************/
  v_ret_code  NUMBER(3);
BEGIN
  C_DBGMSG('C_Y0203Q', 'C_Y0202Q.fn_y0202q_main ...');
  C_DBGMSG('C_Y0203Q', TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'));
  v_ret_code := C_Y0202Q.fn_y0202q_main(
    p_jobcode          => '01234567',
    p_execute_datetime => TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS'),
    p_log_directory    => '/work',
    p_ccn              => 'PEVE');
  C_DBGMSG('C_Y0203Q', 'ret_code=' || TO_CHAR(v_ret_code));
  C_DBGMSG('C_Y0203Q', TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'));
EXCEPTION
  WHEN OTHERS THEN
    C_DBGMSG('C_Y0203Q', SQLERRM);
END C_Y0203Q;
/
