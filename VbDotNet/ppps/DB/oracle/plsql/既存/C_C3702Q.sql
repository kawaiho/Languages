CREATE OR REPLACE PACKAGE C_C3702Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 顧客支給品単価決定処理
  概要   : 単価が決定した顧客支給品について、注文データおよび受入データを補正
           する。
  名前   : C_C3702Q
  履歴   :
    2010-04-09  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 顧客支給品単価決定処理
  PROCEDURE pr_update_zero_price_data(
    p_ccn                     IN  VARCHAR2,
    p_cussup_prc_setup_date   IN  VARCHAR2,
    p_user_id                 IN  VARCHAR2,
    p_program_id              IN  VARCHAR2,
    p_ret_code                OUT NUMBER);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_no_data    CONSTANT NUMBER := 1;         -- データなし
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_C3702Q;
/
CREATE OR REPLACE PACKAGE BODY C_C3702Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C3702Q';
  c_source_issi         CONSTANT NUMBER := 5;         -- 独立需要出庫
  c_source_prec         CONSTANT NUMBER := 9;         -- 購買受入
  c_source_qual_inv     CONSTANT NUMBER := 3;         -- 在庫別
  c_source_qual_spo     CONSTANT NUMBER := 10;        -- 購買オーダ（在庫）
  c_source_qual_po      CONSTANT NUMBER := 11;        -- 購買オーダ

  -- グローバル変数
  g_c205d_count         NUMBER;                   -- [peve受入履歴] 更新件数
  g_rec_hist_count      NUMBER;                   -- [受入履歴明細] 更新件数
  g_itrn_his_count      NUMBER;                   -- [入出庫履歴] 更新件数
  g_po_hdr_count        NUMBER;                   -- [購買オーダヘッダ] 更新件数
  g_po_count            NUMBER;                   -- [購買オーダ明細] 更新件数
  g_c203d_count         NUMBER;                   -- [外付PO納入便情報] 更新件数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

  -- 受入データの更新
  PROCEDURE pr_update_receipt_data(
    p_ccn                     IN  VARCHAR2,
    p_cussup_prc_setup_date   IN  VARCHAR2,
    p_user_id                 IN  VARCHAR2,
    p_program_id              IN  VARCHAR2);

  -- 注文データの更新
  PROCEDURE pr_update_order_data(
    p_ccn                     IN  VARCHAR2,
    p_cussup_prc_setup_date   IN  VARCHAR2,
    p_user_id                 IN  VARCHAR2,
    p_program_id              IN  VARCHAR2);

  -- 処理結果の追加
  PROCEDURE pr_add_update_count(
    p_ccn         IN  VARCHAR2,
    p_user_id     IN  VARCHAR2,
    p_program_id  IN  VARCHAR2);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 顧客支給品単価決定処理
  概要   : 単価が決定した顧客支給品について、注文データおよび受入データを補正
           する。
  名前   : pr_update_zero_price_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                   : IN  会社コード
    p_cussup_prc_setup_date : IN  単価反映日
    p_user_id               : IN  ユーザID
    p_program_id            : IN  プログラムID
    p_ret_code              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_update_zero_price_data(
  p_ccn                     IN  VARCHAR2,
  p_cussup_prc_setup_date   IN  VARCHAR2,
  p_user_id                 IN  VARCHAR2,
  p_program_id              IN  VARCHAR2,
  p_ret_code                OUT NUMBER)
IS

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_update_zero_price_data';

  -- 更新件数を初期化
  g_c205d_count    := 0;
  g_rec_hist_count := 0;
  g_itrn_his_count := 0;
  g_po_hdr_count   := 0;
  g_po_count       := 0;
  g_c203d_count    := 0;

  -- 受入データを更新
  pr_update_receipt_data(
    p_ccn                   => p_ccn,
    p_cussup_prc_setup_date => p_cussup_prc_setup_date,
    p_user_id               => p_user_id,
    p_program_id            => p_program_id);

  -- 注文データを更新
  pr_update_order_data(
    p_ccn                   => p_ccn,
    p_cussup_prc_setup_date => p_cussup_prc_setup_date,
    p_user_id               => p_user_id,
    p_program_id            => p_program_id);

  -- 処理結果を追加
  pr_add_update_count(
    p_ccn        => p_ccn,
    p_user_id    => p_user_id,
    p_program_id => p_program_id);

  COMMIT;

  IF g_c205d_count = 0 AND g_po_count = 0 THEN

    -- 処理結果コード：データなしを設定
    p_ret_code := c_ret_code_no_data;

  ELSE

    -- 処理結果コード：正常終了を設定
    p_ret_code := c_ret_code_ok;

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;

END pr_update_zero_price_data;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 受入データの更新
  概要   : 顧客支給品単価未決定の受入データ [受入履歴明細]、[入出庫履歴]、
           [peve受入履歴] の単価、金額情報を更新する。
  名前   : pr_update_receipt_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                   : IN  会社コード
    p_cussup_prc_setup_date : IN  単価反映日
    p_user_id               : IN  ユーザID
    p_program_id            : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_update_receipt_data(
  p_ccn                     IN  VARCHAR2,
  p_cussup_prc_setup_date   IN  VARCHAR2,
  p_user_id                 IN  VARCHAR2,
  p_program_id              IN  VARCHAR2)
IS

  -- [peve受入履歴] 顧客支給品単価未決定エントリを検索
  CURSOR cur_c205d IS
    SELECT s.mas_loc,
           s.recv_no,
           s.item,
           s.revision,
           s.buy_um,
           s.stock_um,
           s.ref_type,
           s.ref,
           s.ref_line,
           s.unit_price
      FROM (
             SELECT c.mas_loc,
                    c.recv_no,
                    c.item,
                    c.revision,
                    c.buy_um,
                    c.stock_um,
                    c.ref_type,
                    c.ref,
                    c.ref_line,
                    p.unit_price,
                    ROW_NUMBER() OVER (
                      PARTITION BY c.mas_loc, c.recv_no
                      ORDER BY p.iven_pd_date ASC
                    ) iven_pq_row_number
               FROM c_c205d c
              INNER JOIN iven_pq p
                      ON p.ccn      = c.ccn
                     AND p.item     = c.item
                     AND p.revision = c.revision
                     AND p.vendor   = c.vendor
                     AND p.pur_loc  = c.pur_loc
                     AND p.iven_pd_date >= c.rec_date
              WHERE c.ccn            = p_ccn
                AND c.buy_unit_price = 0
                AND EXISTS (
                      SELECT *
                        FROM itccnadd i
                       WHERE i.ccn      = c.ccn
                         AND i.item     = c.item
                         AND i.revision = c.revision
                         AND i.cust_supplied = 'Y')
             ) s
       WHERE s.iven_pq_row_number = 1
       ORDER BY s.recv_no ASC;

  v_um_scalar           um_gen_s.um_scalar%TYPE;  -- 作業用単位変換係数
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_receipt_data';

  -- [peve受入履歴] 顧客支給品単価未決定エントリを取得
  FOR rec IN cur_c205d LOOP

    -- [peve受入履歴] を更新
    UPDATE c_c205d c
       SET c.buy_unit_price = rec.unit_price,
           c.buy_amt        = CEIL(c.buy_qty * rec.unit_price),
           c.delv_amt       = CEIL(c.delv_qty * rec.unit_price),
           c.cussup_prc_setup_date =
             TO_DATE(p_cussup_prc_setup_date, 'YYYYMMDD'),
           c.lock_date      = TRUNC(SYSDATE),
           c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           c.update_program = p_program_id,
           c.update_id      = p_user_id
     WHERE c.ccn     = p_ccn
       AND c.mas_loc = rec.mas_loc
       AND c.recv_no = rec.recv_no;

    g_c205d_count := g_c205d_count + 1;

    CASE

      WHEN rec.ref_type = 'RECH' THEN
      -- 購買オーダ受入の場合

        v_um_scalar := 1;

        IF rec.buy_um != rec.stock_um THEN
        -- 購買単価と在庫単価が異なる場合

          -- 単位変換係数を取得
          SELECT u.um_scalar
            INTO v_um_scalar
            FROM um_gen_s u
           WHERE u.um_in  = rec.buy_um
             AND u.um_out = rec.stock_um;

        END IF;

        -- [受入履歴明細] を更新
        UPDATE rec_hist r
           SET r.buy_unit_price   = rec.unit_price,
               r.stock_unit_price = ROUND(rec.unit_price / v_um_scalar, 4)
         WHERE r.ccn      = p_ccn
           AND r.mas_loc  = rec.mas_loc
           AND r.receiver = rec.ref
           AND r.rec_line = rec.ref_line;

        g_rec_hist_count := g_rec_hist_count + 1;

        -- [入出庫履歴] を更新
        UPDATE itrn_his h
           SET h.buy_sell_cost = rec.unit_price
         WHERE h.ccn         = p_ccn
           AND h.mas_loc     = rec.mas_loc
           AND h.item        = rec.item
           AND h.revision    = rec.revision
           AND h.source      = c_source_prec        --  9
           AND h.source_qual = c_source_qual_po     -- 11
           AND h.receiver    = rec.ref
           AND h.rec_line    = rec.ref_line;

        g_itrn_his_count := g_itrn_his_count + SQL%ROWCOUNT;

      WHEN rec.ref_type = 'MVTK' THEN
      -- 手書き注文受入または返品の場合

        -- [入出庫履歴] を更新
        UPDATE itrn_his h
           SET h.buy_sell_cost = rec.unit_price
         WHERE h.ccn      = p_ccn
           AND h.mas_loc  = rec.mas_loc
           AND h.item     = rec.item
           AND h.revision = rec.revision
           AND ( ( h.source      = c_source_issi          --  5
               AND h.source_qual = c_source_qual_inv )    --  3
             OR  ( h.source      = c_source_prec          --  9
               AND h.source_qual = c_source_qual_spo ) )  -- 10
           AND h.ref = rec.ref;                           -- 移動チケット番号

        g_itrn_his_count := g_itrn_his_count + SQL%ROWCOUNT;

    END CASE;

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_receipt_data;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 注文データの更新
  概要   : 顧客支給品単価未決定の注文データ [購買オーダヘッダ]、
           [購買オーダ明細]、[外付PO納入便情報] の単価、金額情報を更新する。
  名前   : pr_update_order_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                   : IN  会社コード
    p_cussup_prc_setup_date : IN  単価反映日
    p_user_id               : IN  ユーザID
    p_program_id            : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_update_order_data(
  p_ccn                     IN  VARCHAR2,
  p_cussup_prc_setup_date   IN  VARCHAR2,
  p_user_id                 IN  VARCHAR2,
  p_program_id              IN  VARCHAR2)
IS

  -- [購買オーダ明細] 顧客支給品単価未決定エントリを検索
  CURSOR cur_po IS
    SELECT s.po_num,
           s.po_line,
           s.unit_price
      FROM (
             SELECT o.po_num,
                    o.po_line,
                    p.unit_price,
                    ROW_NUMBER() OVER (
                      PARTITION BY o.po_num, o.po_line
                      ORDER BY p.iven_pd_date ASC
                    ) iven_pq_row_number
               FROM po o
              INNER JOIN po_hdr h
                      ON h.pur_ccn = o.pur_ccn
                     AND h.po_num  = o.po_num
              INNER JOIN iven_pq p
                      ON p.ccn      = o.pur_ccn
                     AND p.item     = o.item
                     AND p.revision = o.revision
                     AND p.vendor   = h.vendor
                     AND p.pur_loc  = h.pur_loc
                     AND p.iven_pd_date >= o.reqd_date
              WHERE o.pur_ccn    = p_ccn
                AND o.unit_price = 0
                AND EXISTS (
                      SELECT *
                        FROM itccnadd i
                       WHERE i.ccn      = o.pur_ccn
                         AND i.item     = o.item
                         AND i.revision = o.revision
                         AND i.cust_supplied = 'Y')
             ) s
       WHERE s.iven_pq_row_number = 1
       ORDER BY s.po_num ASC,
                s.po_line ASC;

  v_tot_delv_amt        NUMBER;                   -- 作業用合計納入予定金額
  v_tot_rec_amt         NUMBER;                   -- 作業用合計受入金額
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_order_data';

  -- [購買オーダ明細] 顧客支給品単価未決定エントリを取得
  FOR rec IN cur_po LOOP

    -- [外付PO納入便情報] を更新
    UPDATE c_c203d c
       SET c.delv_amt     = CEIL(c.delv_qty * rec.unit_price),
           c.delv_rec_amt = (
             SELECT NVL(SUM(d.buy_amt), 0)
               FROM c_c205d d
              WHERE d.ccn           = c.pur_ccn
                AND d.order_num     = c.po_num
                AND d.order_line    = c.po_line
                AND d.order_del_num = c.po_del_num
                AND d.delv_num      = c.delv_num),
           c.lock_date      = TRUNC(SYSDATE),
           c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
           c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           c.update_program = p_program_id,
           c.update_id      = p_user_id
     WHERE c.pur_ccn = p_ccn
       AND c.po_num  = rec.po_num
       AND c.po_line = rec.po_line
    RETURNING SUM(c.delv_amt),
              SUM(c.delv_rec_amt)
         INTO v_tot_delv_amt,
              v_tot_rec_amt;

    g_c203d_count := g_c203d_count + SQL%ROWCOUNT;

    -- [購買オーダ明細] を更新
    UPDATE po o
       SET o.unit_price   = rec.unit_price,
           o.rec_amt      = v_tot_rec_amt,
           o.rec_home_amt = v_tot_rec_amt,
           o.user_num2    = TO_NUMBER(p_cussup_prc_setup_date),
           o.zero_price_reason = (CASE WHEN rec.unit_price = 0 THEN o.zero_price_reason 
                                       ELSE ' '
                                   END)
     WHERE o.pur_ccn = p_ccn
       AND o.po_num  = rec.po_num
       AND o.po_line = rec.po_line;

    g_po_count := g_po_count + 1;

    -- [購買オーダヘッダ] を更新
    UPDATE po_hdr h
       SET h.tot_rec_amt       = v_tot_rec_amt,
           h.tot_rec_home_amt  = v_tot_rec_amt,
           h.tot_open_amt      = v_tot_delv_amt - v_tot_rec_amt,
           h.tot_open_home_amt = v_tot_delv_amt - v_tot_rec_amt
     WHERE h.pur_ccn = p_ccn
       AND h.po_num  = rec.po_num;

    g_po_hdr_count := g_po_hdr_count + 1;

  END LOOP;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_order_data;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 処理結果の追加
  概要   :
  名前   : pr_add_update_count
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
*******************************************************************************/
PROCEDURE pr_add_update_count(
  p_ccn         IN  VARCHAR2,
  p_user_id     IN  VARCHAR2,
  p_program_id  IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

  -- 内部プロシジャ：処理結果「更新件数」の追加
  PROCEDURE pr_put_log(x_message IN VARCHAR2) IS

  BEGIN

    INSERT
      INTO c_x203d (
           log_date,
           log_time,
           logger,
           log_level,
           logon_id,
           message,
           lock_date,
           lock_time,
           insert_dtm,
           insert_program,
           insert_id,
           update_dtm,
           update_program,
           update_id)
    VALUES (
           TRUNC(SYSDATE),
           TO_CHAR(SYSTIMESTAMP,'HH24:MI:SS:FF9'),
           p_program_id,
           'INFO',
           p_user_id,
           x_message,
           TRUNC(SYSDATE),
           TO_CHAR(SYSDATE, 'HH24MISS'),
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           p_program_id,
           p_user_id,
           TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
           p_program_id,
           p_user_id);

    RETURN;

  END pr_put_log;

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_update_count';

  -- 処理結果: [購買オーダヘッダ] 更新件数の追加
  pr_put_log(
    '[購買オーダヘッダ] : UPDATE COUNT = [' ||
      TO_CHAR(g_po_hdr_count, 'FM99990') || '件]');

  -- 処理結果: [購買オーダ明細] 更新件数の追加
  pr_put_log(
    '[購買オーダ明細] : UPDATE COUNT = [' ||
      TO_CHAR(g_po_count, 'FM99990') || '件]');

  -- 処理結果: [外付PO納入便情報] 更新件数の追加
  pr_put_log(
    '[外付PO納入便情報] : UPDATE COUNT = [' ||
      TO_CHAR(g_c203d_count, 'FM99990') || '件]');

  -- 処理結果: [受入履歴明細] 更新件数の追加
  pr_put_log(
    '[受入履歴明細] : UPDATE COUNT = [' ||
      TO_CHAR(g_rec_hist_count, 'FM99990') || '件]');

  -- 処理結果: [入出庫履歴] 更新件数の追加
  pr_put_log(
    '[入出庫履歴] : UPDATE COUNT = [' ||
      TO_CHAR(g_itrn_his_count, 'FM99990') || '件]');

  -- 処理結果: [peve受入履歴] 更新件数の追加
  pr_put_log(
    '[peve受入履歴] : UPDATE COUNT = [' ||
      TO_CHAR(g_c205d_count, 'FM99990') || '件]');

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_update_count;

END C_C3702Q;
/
