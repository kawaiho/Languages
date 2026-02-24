CREATE OR REPLACE PACKAGE C_C2102Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 注文受入検証
  概要   : 指定された注文が受入可能か検証し、結果を返す。
  名前   : C_C2102Q
  履歴   :
    2010-06-23  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 注文受入検証
  PROCEDURE pr_check_po_rec(
    p_ccn             IN  VARCHAR2,
    p_mas_loc         IN  VARCHAR2,
    p_po_num          IN  VARCHAR2,
    p_po_line         IN  VARCHAR2,
    p_po_del_num      IN  VARCHAR2,
    p_delv_num        IN  VARCHAR2,
    p_delv_issue_no   IN  VARCHAR2,
    p_print_rev       IN  VARCHAR2,
    p_error           OUT VARCHAR2);

END C_C2102Q;
/

CREATE OR REPLACE PACKAGE BODY C_C2102Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C2102Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_glovia_null_number  CONSTANT NUMBER := 0;           -- Glovia.comの空数値
  c_order_type_po       CONSTANT VARCHAR2(1) := 'P';    -- 購買オーダ
  c_yes                 CONSTANT VARCHAR2(1) := 'Y';    -- Yes
  c_error_not_last_delv_slip  CONSTANT VARCHAR2(5) := 'W0439';  -- 最新納品書でない
  c_error_abnormal_end        CONSTANT VARCHAR2(5) := 'E0001';  -- 異常終了

  -- グローバル変数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 注文受入検証
  概要   : 指定された注文が受入可能か検証し、結果を返す。
  名前   : pr_check_po_rec
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn           : IN  会社コード
    p_mas_loc       : IN  マスタLOC
    p_po_num        : IN  購買オーダ番号
    p_po_line       : IN  購買オーダ明細番号
    p_po_del_num    : IN  購買オーダ納入明細番号
    p_delv_num      : IN  納入便番号
    p_delv_issue_no : IN  納品書発行番号
    p_print_rev     : IN  印刷版数
    p_error         : OUT 検証結果（正常時： NULL,
                                    異常時： エラーメッセージまたは
                                             エラーメッセージCD
*******************************************************************************/
PROCEDURE pr_check_po_rec(
  p_ccn             IN  VARCHAR2,
  p_mas_loc         IN  VARCHAR2,
  p_po_num          IN  VARCHAR2,
  p_po_line         IN  VARCHAR2,
  p_po_del_num      IN  VARCHAR2,
  p_delv_num        IN  VARCHAR2,
  p_delv_issue_no   IN  VARCHAR2,
  p_print_rev       IN  VARCHAR2,
  p_error           OUT VARCHAR2)
IS

  v_char                VARCHAR2(1);              -- 作業用１文字

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_check_po_rec';

  -- SFDCオーダ受入検証
  SFPOREC.check_order_num(
    p_ccn       => p_ccn,
    p_mas_loc   => p_mas_loc,
    p_type      => c_order_type_po,
    p_order_num => p_po_num,
    p_error     => p_error);

  IF p_error IS NOT NULL THEN
    GOTO lb_exit;
  END IF;

  -- 納品書印刷状態チェック
  BEGIN

    SELECT 'Y'
      INTO v_char
      FROM c_c207d c
     WHERE c.ccn           = p_ccn
       AND c.delv_issue_no = p_delv_issue_no
       AND c.print_flg     = c_yes
       AND c.print_rev     = p_print_rev;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      -- 検証結果：最新納品書でないを設定
      p_error := c_error_not_last_delv_slip;
      GOTO lb_exit;

  END;

  -- 最新納品書印刷済チェック
  BEGIN

    SELECT 'Y'
      INTO v_char
      FROM c_c203d c
     WHERE c.pur_ccn     = p_ccn
       AND c.po_num      = p_po_num
       AND c.po_line     = p_po_line
       AND c.po_del_num  = p_po_del_num
       AND c.delv_num    = p_delv_num
       AND c.chg_div_new = c_glovia_null_string;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      -- 検証結果：最新納品書でないを設定
      p_error := c_error_not_last_delv_slip;
      GOTO lb_exit;

  END;

  -- 検証結果：正常（NULL）を設定
  p_error := NULL;

<<lb_exit>>
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 検証結果：異常終了を設定
    p_error := c_error_abnormal_end;

END pr_check_po_rec;

END C_C2102Q;
/
