CREATE OR REPLACE PACKAGE GLOVIA.C_C0902Q IS
/*******************************************************************************
  V1.001  2009-12-09  CR)TAKAHASHI  新規作成
  [機能概要]
  － 指定された会社コードと品番（省略時は条件除外）の現在オープン中のPO関連
     テーブルをクローズする。
  V2.001  2014-04-21  FW)ISHIGURO  修正
  － 品目が予約管理品の場合、[無償支給品予約情報]予約残数に購買残数を加算する。

*******************************************************************************/

  -- 購買オーダクローズ
  PROCEDURE pr_C0902Q_Main(
      p_ccn       IN  ccn.ccn%TYPE,
      p_item      IN  item_ccn.item%TYPE,
      p_revision  IN  item_ccn.revision%TYPE,
      p_retcd     OUT NUMBER);

END C_C0902Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C0902Q IS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C0902Q';

  -- カーソル定義
  CURSOR cur_po(
      p_ccn       IN  ccn.ccn%TYPE,
      p_item      IN  item_ccn.item%TYPE,
      p_revision  IN  item_ccn.revision%TYPE
)
  IS
    SELECT
         h.pur_ccn
        ,h.po_num
        ,h.ccn
        ,h.mas_loc
        ,h.pur_loc
        ,h.vendor
        ,h.num_lines_closed
        ,h.closed_date  AS hdr_closed_date
        ,h.ord_status
        ,h.tot_rec_amt
        ,h.tot_open_amt
        ,h.tot_open_home_amt
        ,p.po_line
        ,p.item
        ,p.revision
        ,p.qty_ord
        ,p.qty_rec
        ,p.reqd_date
        ,p.closed_date  AS po_closed_date
        ,p.unit_price
        ,i.agc
        ,i.stock
     FROM
         po_hdr h
         LEFT OUTER JOIN po p
             ON h.pur_ccn  = p.pur_ccn
           AND  h.po_num   = p.po_num
           AND  h.po_num   = p.po_num
         LEFT OUTER JOIN item_ccn i
             ON p.ccn      = i.ccn
           AND  p.item     = i.item
           AND  p.revision = i.revision
     WHERE
            h.pur_ccn = p_ccn
        AND h.num_lines_closed = 0
        AND h.closed_date IS NULL
        AND p.closed_date IS NULL
        AND ( (p.item = p_item
               AND p.revision = p_revision)
            OR
              (p_item = ' ' OR p_item IS NULL) );

  -- グローバル定数定義
  gcv_error            CONSTANT NUMBER  := -1;   -- 異常終了
  gcv_notfound         CONSTANT NUMBER  :=  0;   -- 該当データ無し
  gcv_status_open      CONSTANT CHAR(1) := 'P';  -- ステータス：オープン
  gcv_status_close     CONSTANT CHAR(1) := 'C';  -- ステータス：クローズ
  gcv_stock_Y          CONSTANT CHAR(1) := 'Y';  -- 在庫管理する（在庫管理品）
  gcv_closeline        CONSTANT NUMBER  :=  1;   -- クローズしたライン数：1（クローズ）
  gcv_openline         CONSTANT NUMBER  :=  0;   -- クローズしたライン数：0（オープン中）
  gcv_type_PO          CONSTANT CHAR(2) := 'PO'; -- オーダ種別：購買オーダ

  -- グローバル変数定義
  gv_rec_count         NUMBER  := 0;
  gv_ord_status        po_hdr.ord_status%TYPE;
  gv_mrp_or_mps        item_ccn.mrp_or_mps%TYPE;
  gv_num_lines_closed  NUMBER;
  gv_home_currency     ccn.currency%TYPE;
  gv_tot_open_amt      po_hdr.tot_open_amt%TYPE;
  gv_tot_open_home_amt po_hdr.tot_open_home_amt%TYPE;
  gv_exception_id      VARCHAR2(50);

  -- プロシジャ宣言

  -- 購買オーダ変更
  PROCEDURE update_po(
    p_ccn       IN  ccn.ccn%TYPE,
    rec_cur_po  IN  cur_po%ROWTYPE);

  -- 2014-04-21 fw)ishiguro add-start v2.001
  -- [無償支給品予約情報]予約残数更新
  PROCEDURE pr_update_c219d_leav_resv_qty(
    p_rec_po    IN  cur_po%ROWTYPE,
    p_open_qty  IN  po.qty_ord%TYPE);
  -- 2014-04-21 fw)ishiguro add-end

/*******************************************************************************
  タイプ : プロシジャ
  名前   : 購買オーダ一括クローズ
  機能   : 現在オープン中の購買オーダをクローズする。
--------------------------------------------------------------------------------
  パラメタ一覧
    名前       : 機能
--------------------------------------------------------------------------------
    p_ccn      : IN  CCN
    p_item     : IN  CCN
    p_revision : IN  CCN
    p_retcd    : OUT 返り値（0: 該当なし、-1: 異常終了、1以上：正常終了）
*******************************************************************************/
PROCEDURE pr_C0902Q_Main(
    p_ccn       IN  ccn.ccn%TYPE,
    p_item      IN  item_ccn.item%TYPE,
    p_revision  IN  item_ccn.revision%TYPE,
    p_retcd     OUT NUMBER)
IS

BEGIN

  p_retcd := gcv_error;     -- 異常終了を初期設定
  gv_rec_count := 0;        -- 削除件数を初期化

  -- 明細クローズラインをセット（PO_LINEは1ラインのみ）
  gv_num_lines_closed := gcv_closeline;

  -- オープン中の購買オーダ情報の取得
  FOR rec_cur_po IN cur_po(p_ccn, p_item, p_revision) LOOP

    BEGIN

      gv_exception_id := '[pr_C0902Q_Main.select-item_ccn]';

      gv_exception_id := '[pr_C0902Q_Main.1]';

      -- 購買オーダの変更(close)
      update_po(p_ccn,rec_cur_po);

      -- 排他エラー時は処理終了
      IF gv_rec_count = gcv_error THEN
        EXIT;
      END IF;

    EXCEPTION
      WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20999, gv_exception_id || ' ' || SQLERRM);
    END;

  END LOOP;   -- cursor cur_po

  p_retcd := gv_rec_count;     -- 正常終了を設定

EXCEPTION

  WHEN OTHERS THEN
    -- 例外時は、結果コード=異常終了で返る。
    NULL;

END pr_C0902Q_Main;

/*******************************************************************************
  タイプ  : プロシジャ
  名前    : 購買オーダ変更
  機能    : [PO_HDR],[PO],[PO_DEL]他を変更する。
--------------------------------------------------------------------------------
  パラメタ一覧
    名前       : 機能
--------------------------------------------------------------------------------
    p_ccn      : CCN
    rec_cur_po : cur_po行
*******************************************************************************/
PROCEDURE update_po(
  p_ccn       IN  ccn.ccn%TYPE,
  rec_cur_po  IN  cur_po%ROWTYPE)
IS

  lv_itrn_his_qty       itrn_his.qty%TYPE;
  upd_del_count         NUMBER  := 0;

BEGIN

  -- 購買オーダ数の変化を計算する
  lv_itrn_his_qty := 0;
  -- クローズ時は、未受入数を計算する
  lv_itrn_his_qty := rec_cur_po.qty_rec - rec_cur_po.qty_ord;

  -- 合計未処理金額の計算
  gv_exception_id := '[update_po.C_B8401Q.u_sygiv]';
  -- クローズ時は、受入数＊単価－合計受入金額
  gv_tot_open_amt := rec_cur_po.qty_rec * rec_cur_po.unit_price;

  gv_tot_open_amt := ROUND(gv_tot_open_amt,0);
  gv_tot_open_amt := gv_tot_open_amt - rec_cur_po.tot_rec_amt;
  gv_tot_open_home_amt := gv_tot_open_amt;

  -- [購買ヘッダ] の変更
  gv_exception_id := '[update_po.update-po_hdr]';
  UPDATE po_hdr
     SET
         num_lines_closed = gv_num_lines_closed,
         closed_date = TRUNC(SYSDATE),
         ord_status = gcv_status_close,
         tot_open_amt = NVL(gv_tot_open_amt,tot_open_amt),
         tot_open_home_amt = NVL(gv_tot_open_home_amt,tot_open_home_amt)
   WHERE pur_ccn = rec_cur_po.pur_ccn
     AND po_num = LPAD(rec_cur_po.po_num,20,' ')
     AND num_lines_closed = 0
     AND closed_date IS NULL
     AND ord_status = gcv_status_open;

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- クローズ時は、関連データを削除する

  -- [購買オープン] の削除
  gv_exception_id := '[update_po.delete-p_openpo]';
  DELETE
    FROM p_openpo
   WHERE pur_ccn = rec_cur_po.pur_ccn
     AND po_num = LPAD(rec_cur_po.po_num,20,' ');

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- [オーダタイプ] の削除
  gv_exception_id := '[update_po.delete-ord_type]';
  DELETE
    FROM ord_type
   WHERE ccn = rec_cur_po.pur_ccn
     AND order_num = LPAD(rec_cur_po.po_num,20,' ')
     AND order_type = gcv_status_open;

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- [仕入先オーダ] の削除
  gv_exception_id := '[update_po.delete-ven_ord]';
  DELETE
    FROM ven_ord
   WHERE ccn = rec_cur_po.pur_ccn
     AND vendor = rec_cur_po.vendor
     AND pur_loc = rec_cur_po.pur_loc
     AND order_num = LPAD(rec_cur_po.po_num,20,' ')
     AND order_type = gcv_status_open;

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  gv_exception_id := '[update_po.2]';

  -- [購買オーダ] の変更
  gv_exception_id := '[update_po.update-po]';
  UPDATE po
     SET closed_date = TRUNC(SYSDATE)
   WHERE pur_ccn = rec_cur_po.pur_ccn
     AND po_num = LPAD(rec_cur_po.po_num,20,' ')
     AND po_line = LPAD(rec_cur_po.po_line,4,'0')
     AND closed_date IS NULL;

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- 2014-04-21 fw)ishiguro add-start v2.001
  gv_exception_id := '[update_po.update-c_c219d]';

  -- 品目が予約管理品の場合、[無償支給品予約情報]予約残数に購買残数を加算
  pr_update_c219d_leav_resv_qty(rec_cur_po, lv_itrn_his_qty * -1);

  IF gv_rec_count = gcv_error THEN
    -- エラーがあった場合、即終了
    RETURN;
  END IF;
  -- 2014-04-21 fw)ishiguro add-end

  gv_exception_id := '[update_po.insert-itrn_his]';

  IF rec_cur_po.stock = gcv_stock_Y AND lv_itrn_his_qty != 0 THEN

    INSERT INTO itrn_his(
        ccn,
        mas_loc,
        item,
        revision,
        itrn_his_date,
        itrn_his_terminal,
        itrn_his_time,
        itrn_his_seq,
        source,
        source_qual,
        ref,
        ref_line,
        agc,
        pur_ccn,
        vendor,
        pur_loc,
        qty,
        usr_,
        posting_date)
      VALUES(
          p_ccn,
          rec_cur_po.mas_loc,
          rec_cur_po.item,
          rec_cur_po.revision,
          TRUNC(SYSDATE),
          NVL(GLOVIA.term, ' '),
          TO_CHAR(SYSDATE,'hh24miss'),
          LPAD(TO_CHAR(itrn_his_seq.nextval),3,'0'),
          10,
          9,
          LPAD(rec_cur_po.po_num,20,' '),
          LPAD(rec_cur_po.po_line,4,'0'),
          rec_cur_po.agc,
          rec_cur_po.pur_ccn,
          rec_cur_po.vendor,
          rec_cur_po.pur_loc,
          lv_itrn_his_qty,
          NVL(GLOVIA.opr, ' '),
          TRUNC(SYSDATE));

  END IF;

  -- [購買品目] の変更
  gv_exception_id := '[update_po.update-po_item]';
  UPDATE po_item
     SET po_hdr_ord_status = gcv_status_close
   WHERE ccn = p_ccn
     AND pur_ccn = rec_cur_po.pur_ccn
     AND item = rec_cur_po.item
     AND revision = rec_cur_po.revision
     AND po_num = LPAD(rec_cur_po.po_num,20,' ')
     AND po_line = LPAD(rec_cur_po.po_line,4,'0')
     AND po_hdr_ord_status = gcv_status_open;

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- [購買MRP] の削除
  gv_exception_id := '[update_po.delete-po_mrp]';

  DELETE
    FROM po_mrp
   WHERE ccn = p_ccn
     AND mas_loc = rec_cur_po.mas_loc
     AND item = rec_cur_po.item
     AND revision = rec_cur_po.revision
     AND po_num = LPAD(rec_cur_po.po_num,20,' ')
     AND po_line = LPAD(rec_cur_po.po_line,4,'0');

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- [品目オーダ] の削除
  gv_exception_id := '[update_po.delete-item_ord]';

  DELETE
    FROM item_ord
   WHERE ccn = p_ccn
     AND mas_loc = rec_cur_po.mas_loc
     AND item = rec_cur_po.item
     AND revision = rec_cur_po.revision
     AND vendor = rec_cur_po.vendor
     AND pur_loc = rec_cur_po.pur_loc
     AND order_num = LPAD(rec_cur_po.po_num,20,' ')
     AND order_type = gcv_status_open
     AND order_line = LPAD(rec_cur_po.po_line,4,'0');

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- [MPS詳細] の削除
  gv_exception_id := '[update_po.delete-mpsfdet]';

  DELETE
    FROM mpsfdet
    WHERE ccn          = p_ccn
      AND item         = rec_cur_po.item
      AND revision     = rec_cur_po.revision
      AND mps_date     = rec_cur_po.reqd_date
      AND mps_ref      = gcv_type_PO
      AND mps_ref_doc  = LPAD(rec_cur_po.po_num,20,' ')
      AND mps_ref_line = LPAD(rec_cur_po.po_line,4,'0');

  -- 対象0件の場合、排他エラーのため処理終了
  upd_del_count := SQL%ROWCOUNT;

  IF upd_del_count = 0 THEN
    gv_rec_count := gcv_error;
    RETURN;
  END IF;

  -- 削除件数をカウントアップ
  gv_rec_count := gv_rec_count + 1;

EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20999, gv_exception_id || ' ' || SQLERRM);

END update_po;

-- 2014-04-21 fw)ishiguro add-start v2.001
/*******************************************************************************
  タイプ  : プロシジャ
  名前    : [無償支給品予約情報]予約残数更新
  機能    : 品目が予約管理品の場合、[無償支給品予約情報]予約残数に購買残数を加算
--------------------------------------------------------------------------------
  パラメタ一覧
    名前           : 機能
--------------------------------------------------------------------------------
    p_rec_po       : cur_po行
    p_itrn_his_qty : 未受入数
*******************************************************************************/
PROCEDURE pr_update_c219d_leav_resv_qty(
  p_rec_po    IN  cur_po%ROWTYPE,
  p_open_qty  IN  po.qty_ord%TYPE)
IS

  v_rsv_mng_item_flg  VARCHAR2(1);                -- 作業用予約管理品フラグ
  v_open_qty          po.qty_ord%TYPE;            -- 作業用未受入数
  v_leav_resv_qty     c_c219d.leav_resv_qty%TYPE; -- 作業用予約残数

BEGIN

  -- 予約管理品フラグを取得
  gv_exception_id := '[pr_update_c219d_leav_resv_qty.select-c_a105d]';
  SELECT NVL(SUBSTR(a.user_alpha2, 7, 1), ' ')
    INTO v_rsv_mng_item_flg
    FROM c_a105d a
   WHERE a.ccn      = p_rec_po.pur_ccn
     AND a.item     = p_rec_po.item
     AND a.revision = p_rec_po.revision;

  IF v_rsv_mng_item_flg = 'Y' THEN
    -- 予約管理品の場合

    DECLARE

      -- [無償支給品予約情報]予約ありエントリ検索カーソル
      CURSOR cur_c219d IS
        SELECT c.ccn,
               c.delv_yymm,
               c.vendor,
               c.item,
               c.revision,
               c.resv_qty,
               c.spot_qty,
               c.leav_resv_qty
          FROM c_c219d c
         WHERE c.ccn = p_rec_po.pur_ccn
           AND c.delv_yymm IN (
                 SELECT d.delv_yymm
                   FROM c_c219d d
                  WHERE d.ccn      = c.ccn
                    AND d.vendor   = c.vendor
                    AND d.item     = c.item
                    AND d.revision = c.revision
                    AND d.resv_qty + d.spot_qty > d.leav_resv_qty)
           AND c.vendor   = p_rec_po.vendor
           AND c.item     = p_rec_po.item
           AND c.revision = p_rec_po.revision
         ORDER BY c.delv_yymm DESC;

    BEGIN

      v_open_qty := p_open_qty;

      -- [無償支給品予約情報]予約ありエントリ検索
      gv_exception_id := '[pr_update_c219d_leav_resv_qty.select-c_c219d]';
      FOR rec IN cur_c219d LOOP

        IF rec.resv_qty + rec.spot_qty - rec.leav_resv_qty >= v_open_qty THEN
          -- 予約数と予約残数の差分が注文数差分より大きい場合

          v_leav_resv_qty := rec.leav_resv_qty + v_open_qty;
          v_open_qty := 0;

        ELSE
          -- 予約数と予約残数の差分が注文数数差分未満の場合

          v_open_qty := v_open_qty - rec.resv_qty - rec.spot_qty + rec.leav_resv_qty;
          v_leav_resv_qty := rec.resv_qty + rec.spot_qty;

        END IF;

        -- [無償支給品予約情報]予約残数に購買残数を加算
        gv_exception_id := '[pr_update_c219d_leav_resv_qty.update-c_c219d]';
        UPDATE c_c219d c
           SET leav_resv_qty  = v_leav_resv_qty,
               lock_date      = TRUNC(SYSDATE),
               lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
               update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               update_program = c_program_name,
               update_id      = NVL(GLOVIA.term, ' ')
         WHERE c.ccn       = rec.ccn
           AND c.delv_yymm = rec.delv_yymm
           AND c.vendor    = rec.vendor
           AND c.item      = rec.item
           AND c.revision  = rec.revision;

        -- 未受入数が全て処理されたら終了
        EXIT WHEN v_open_qty <= 0;

      END LOOP;

      IF v_open_qty > 0 THEN
        -- 未受入数が全て処理できなかった場合
        -- 処理結果に「エラー」を設定
        gv_rec_count := gcv_error;
      END IF;

    END;

  END IF;

END pr_update_c219d_leav_resv_qty;
-- 2014-04-21 fw)ishiguro add-end

END C_C0902Q;
/
