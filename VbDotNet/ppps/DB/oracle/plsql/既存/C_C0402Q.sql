CREATE OR REPLACE PACKAGE C_C0402Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 注文書印刷前処理
  概要   : 注文書印刷前処理の前処理として、変更があった注文（購買オーダ）を検出
           し、注文書印刷情報 [C_C204D], 納品書印刷情報 [C_C207D], 外付PO納入便
           情報 [C_C203D] の関連情報を変更する。
  名前   : C_C0402Q
  履歴   :
    2010-03-31  CR)ISHIGURO  新規作成  V1.001
    2010-07-06  CR)ISHIGURO  修正  V1.002  A-ST12-093
     1) 入力パラメタに直材フラグを追加し、検索条件に追加する。
     2) 入力パラメタに予算単位グループコードおよび仕入先コードを追加し、
        それぞれ値が空でないときに検索条件に追加する。
*******************************************************************************/

  -- 注文書印刷前処理
  PROCEDURE pr_post_proc_for_c0401s(
    p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
    p_direct_div            IN  c_c202d.direct_div%TYPE,
    p_ret_code              OUT VARCHAR2,
    p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE  DEFAULT '',
    p_vendor                IN  po_hdr.vendor%TYPE                DEFAULT '',
    p_user_id               IN  c_c203d.update_id%TYPE            DEFAULT '',
    p_program_id            IN  c_c203d.update_program%TYPE       DEFAULT '');

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_no_data    CONSTANT NUMBER := 1;         -- データなし
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_C0402Q;
/


CREATE OR REPLACE PACKAGE BODY C_C0402Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C0402Q';

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

  -- [注文書印刷情報] の更新
  PROCEDURE pr_update_c204d(
    p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
    p_direct_div            IN  c_c202d.direct_div%TYPE,
    p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
    p_vendor                IN  po_hdr.vendor%TYPE,
    p_user_id               IN  c_c203d.update_id%TYPE,
    p_program_id            IN  c_c203d.update_program%TYPE);

  -- [納品書印刷情報] の更新
  PROCEDURE pr_update_c207d(
    p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
    p_direct_div            IN  c_c202d.direct_div%TYPE,
    p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
    p_vendor                IN  po_hdr.vendor%TYPE,
    p_user_id               IN  c_c203d.update_id%TYPE,
    p_program_id            IN  c_c203d.update_program%TYPE);

  -- [外付PO納入便情報] の更新
  PROCEDURE pr_update_c203d(
    p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
    p_direct_div            IN  c_c202d.direct_div%TYPE,
    p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
    p_vendor                IN  po_hdr.vendor%TYPE,
    p_user_id               IN  c_c203d.update_id%TYPE,
    p_program_id            IN  c_c203d.update_program%TYPE);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 注文書印刷前処理
  概要   : 注文書印刷前処理の前処理として、変更があった注文（購買オーダ）を検出
           し、注文書印刷情報 [C_C204D], 納品書印刷情報 [C_C207D], 外付PO納入便
           情報 [C_C203D] の関連情報を変更する。
  名前   : pr_post_proc_for_c0401s
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pur_ccn             : IN  購買会社コード
    p_direct_div          : IN  直材区分
    p_ret_code            : OUT 処理結果コード
    p_budget_group_sum_cd : IN  予算単位グループコード（デフォールト値: 空）
    p_vendor              : IN  仕入先コード（デフォールト値: 空）
    p_user_id             : IN  ユーザID（デフォールト値: 空）
    p_program_id          : IN  プログラムID（デフォールト値: 空）
*******************************************************************************/
PROCEDURE pr_post_proc_for_c0401s(
  p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
  p_direct_div            IN  c_c202d.direct_div%TYPE,
  p_ret_code              OUT VARCHAR2,
  p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE  DEFAULT '',
  p_vendor                IN  po_hdr.vendor%TYPE                DEFAULT '',
  p_user_id               IN  c_c203d.update_id%TYPE            DEFAULT '',
  p_program_id            IN  c_c203d.update_program%TYPE       DEFAULT '')
IS

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_post_proc_for_c0401s';

  -- 処理結果コードの初期値として、データなしを設定
  p_ret_code := c_ret_code_no_data;

  -- [注文書印刷情報] を更新
  pr_update_c204d(p_pur_ccn, p_direct_div, p_budget_group_sum_cd, p_vendor,
    p_user_id, p_program_id);

  -- [納品書印刷情報] を更新
  pr_update_c207d(p_pur_ccn, p_direct_div, p_budget_group_sum_cd, p_vendor,
    p_user_id, p_program_id);

  -- [外付PO納入便情報] を更新
  pr_update_c203d(p_pur_ccn, p_direct_div, p_budget_group_sum_cd, p_vendor,
  p_user_id, p_program_id);

  COMMIT;

  -- 処理結果コードを設定
  p_ret_code := c_ret_code_ok;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コードに異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_post_proc_for_c0401s;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [注文書印刷情報] の更新
  概要   : [注文書印刷情報] の印刷フラグをクリアする。
  名前   : pr_update_c204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pur_ccn             : IN  購買会社コード
    p_direct_div          : IN  直材区分
    p_budget_group_sum_cd : IN  予算単位グループコード
    p_vendor              : IN  仕入先コード
    p_user_id             : IN  ユーザID
    p_program_id          : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_update_c204d(
  p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
  p_direct_div            IN  c_c202d.direct_div%TYPE,
  p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
  p_vendor                IN  po_hdr.vendor%TYPE,
  p_user_id               IN  c_c203d.update_id%TYPE,
  p_program_id            IN  c_c203d.update_program%TYPE)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_c204d';

  -- [注文書印刷情報] を更新
  UPDATE c_c204d c
     SET c.print_flg      = ' ',
         c.lock_date      = TRUNC(SYSDATE),
         c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c.update_program = NVL(p_program_id, c_program_name),
         c.update_id      = COALESCE(p_user_id, GLOVIA.term, ' ')
   WHERE (
           c.ccn,
           c.order_issue_no,
           c.order_issue_no_low,
           c.order_issue_no_branch
         ) IN (
           SELECT e.pur_ccn,
                  e.order_issue_no,
                  e.order_issue_no_low,
                  e.order_issue_no_branch
             FROM c_c203d d
            INNER JOIN c_c202d e
                    ON e.pur_ccn    = d.pur_ccn
                   AND e.po_num     = d.po_num
                   AND e.po_line    = d.po_line
                   AND e.direct_div = p_direct_div
            WHERE d.pur_ccn      = p_pur_ccn
              AND d.chg_div_new != ' '
              AND EXISTS (
                    SELECT *
                      FROM po_hdr h
                     WHERE h.pur_ccn = d.pur_ccn
                       AND h.po_num  = d.po_num
                       AND h.vendor  = NVL(RTRIM(p_vendor, ' '), h.vendor)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_c204d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [納品書印刷情報] の更新
  概要   : [納品書印刷情報] の印刷フラグをクリアする。
  名前   : pr_update_c207d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pur_ccn             : IN  購買会社コード
    p_direct_div          : IN  直材区分
    p_budget_group_sum_cd : IN  予算単位グループコード
    p_vendor              : IN  仕入先コード
    p_user_id             : IN  ユーザID
    p_program_id          : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_update_c207d(
  p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
  p_direct_div            IN  c_c202d.direct_div%TYPE,
  p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
  p_vendor                IN  po_hdr.vendor%TYPE,
  p_user_id               IN  c_c203d.update_id%TYPE,
  p_program_id            IN  c_c203d.update_program%TYPE)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_c207d';

  -- [納品書印刷情報] を更新
  UPDATE c_c207d c
     SET c.print_flg      = ' ',
         c.lock_date      = TRUNC(SYSDATE),
         c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c.update_program = NVL(p_program_id, c_program_name),
         c.update_id      = COALESCE(p_user_id, GLOVIA.term, ' ')
   WHERE ( c.ccn, c.delv_issue_no ) IN (
           SELECT d.pur_ccn,
                  d.delv_issue_no
             FROM c_c203d d
            INNER JOIN c_c202d e
                    ON e.pur_ccn    = d.pur_ccn
                   AND e.po_num     = d.po_num
                   AND e.po_line    = d.po_line
                   AND e.direct_div = p_direct_div
            WHERE d.pur_ccn      = p_pur_ccn
              AND d.chg_div_new != ' '
              AND EXISTS (
                    SELECT *
                      FROM po_hdr h
                     WHERE h.pur_ccn = d.pur_ccn
                       AND h.po_num  = d.po_num
                       AND h.vendor  = NVL(RTRIM(p_vendor, ' '), h.vendor)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_c207d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [外付PO納入便情報] の更新
  概要   : [外付PO納入便情報] の納品書発行Noをクリアし、最新注文書変更区分の値
           を注文書変更区分に設定し、最新注文書変更区分をクリアする。
  名前   : pr_update_c203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_pur_ccn             : IN  購買会社コード
    p_direct_div          : IN  直材区分
    p_budget_group_sum_cd : IN  予算単位グループコード
    p_vendor              : IN  仕入先コード
    p_user_id             : IN  ユーザID
    p_program_id          : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_update_c203d(
  p_pur_ccn               IN  c_c203d.pur_ccn%TYPE,
  p_direct_div            IN  c_c202d.direct_div%TYPE,
  p_budget_group_sum_cd   IN  c_x113d.budget_group_sum_cd%TYPE,
  p_vendor                IN  po_hdr.vendor%TYPE,
  p_user_id               IN  c_c203d.update_id%TYPE,
  p_program_id            IN  c_c203d.update_program%TYPE)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_c203d';

  -- [外付PO納入便情報] のuser_alpha1の２桁目（最新注文書変更区分）を初期化しておく
  UPDATE
      c_c203d a
  SET a.user_alpha1 = SUBSTR(user_alpha1, 1, 1) || ' ' || SUBSTR(user_alpha1, 3)
  WHERE
      (a.pur_ccn, a.po_num, a.po_line )IN
          (
          SELECT
              c202d.pur_ccn
             ,c202d.po_num
             ,c202d.po_line
          FROM
              po /* 購買オーダ */
              INNER JOIN
              c_c203d c203d ON /* 外付けPO納入便情報 */
                  po.pur_ccn = c203d.pur_ccn
              AND po.po_num = c203d.po_num
              AND po.po_line = c203d.po_line
              AND c203d.chg_div ! = ' '
              INNER JOIN
              c_c202d c202d ON /* 外付けPO付加情報 */
                  po.pur_ccn = c202d.pur_ccn
              AND po.po_num = c202d.po_num
              AND po.po_line = c202d.po_line
              AND c202d.direct_div = p_direct_div
              INNER JOIN
              c_c204d c204d ON /* 注文書印刷情報 */
                  po.pur_ccn = c204d.ccn
              AND c202d.order_issue_no = c204d.order_issue_no
              AND c204d.print_flg = ' '
          WHERE
              po.pur_ccn = p_pur_ccn
          AND EXISTS
                  (
                  SELECT
                      *
                  FROM
                      po_hdr h
                  WHERE
                      h.pur_ccn = po.pur_ccn
                  AND h.po_num = po.po_num
                  AND h.vendor = NVL(RTRIM(p_vendor ,' '), h.vendor)
                  )
          AND LENGTH(c203d.user_alpha1) > 1 AND SUBSTR(c203d.user_alpha1, 2, 1) != ' '
          );

  -- [外付PO納入便情報] を更新
  UPDATE c_c203d c
     SET c.chg_div        = c.chg_div_new,
         c.user_alpha1    = SUBSTR(user_alpha1, 1, 1) || c.chg_div_new || SUBSTR(user_alpha1, 3),
         c.delv_issue_no  = CASE c.chg_div_new
                              WHEN '1' THEN ' '
                              WHEN '3' THEN 
                                CASE DELV_QTY
                                  WHEN 0 THEN
                                    'Cng Del-Zero'
                                  ELSE
                                    ' '
                                 END
                              ELSE c.delv_issue_no
                            END,
         c.chg_div_new    = ' ',
         c.lock_date      = TRUNC(SYSDATE),
         c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c.update_program = NVL(p_program_id, c_program_name),
         c.update_id      = COALESCE(p_user_id, GLOVIA.term, ' ')
   WHERE ( c.pur_ccn, c.po_num, c.po_line ) IN (
           SELECT f.pur_ccn,
                  f.po_num,
                  f.po_line
             FROM c_c203d d
            INNER JOIN c_c202d e
                    ON e.pur_ccn    = d.pur_ccn
                   AND e.po_num     = d.po_num
                   AND e.po_line    = d.po_line
                   AND e.direct_div = p_direct_div
            INNER JOIN c_c202d f
                    ON f.pur_ccn               = e.pur_ccn
                   AND f.order_issue_no        = e.order_issue_no
                   AND f.order_issue_no_low    = e.order_issue_no_low
                   AND f.order_issue_no_branch = e.order_issue_no_branch
            WHERE d.pur_ccn      = p_pur_ccn
              AND d.chg_div_new != ' '
              AND EXISTS (
                    SELECT *
                      FROM po_hdr h
                     WHERE h.pur_ccn = d.pur_ccn
                       AND h.po_num  = d.po_num
                       AND h.vendor  = NVL(RTRIM(p_vendor, ' '), h.vendor)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_c203d;

END C_C0402Q;
/
