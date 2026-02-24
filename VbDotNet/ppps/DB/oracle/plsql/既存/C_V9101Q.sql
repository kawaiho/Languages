CREATE OR REPLACE PACKAGE C_V9101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : Bus&Task実行情報保持
  概要   : Bus&Task実行時のユーザIDおよびプログラムIDを設定、保持する。
  名前   : C_V9101Q
  履歴   :
    2010-02-12  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- Bus&Task実行情報設定
  PROCEDURE pr_set_user_and_program_id(
    p_user_id     IN  VARCHAR2,
    p_program_id  IN  VARCHAR2);

  -- Bus&Task実行情報（ユーザID, プログラムID）
  g_user_id             VARCHAR2(20);
  g_program_id          VARCHAR2(30);

END C_V9101Q;
/

CREATE OR REPLACE PACKAGE BODY C_V9101Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_V9101Q';

/*******************************************************************************
  タイプ : プロシジャ
  機能   : Bus&Task実行時ユーザID, プログラムID設定
  概要   : Bus&Task実行時のユーザIDおよびプログラムIDを設定する。
  名前   : pr_set_user_and_program_id
--------------------------------------------------------------------------------
  パラメタ一覧
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_set_user_and_program_id(
  p_user_id     IN  VARCHAR2,
  p_program_id  IN  VARCHAR2)
IS

BEGIN

  g_user_id    := p_user_id;
  g_program_id := p_program_id;

  RETURN;

END pr_set_user_and_program_id;

END C_V9101Q;
/
