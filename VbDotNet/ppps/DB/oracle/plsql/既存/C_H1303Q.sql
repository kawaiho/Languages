CREATE OR REPLACE PACKAGE C_H1303Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 在庫期間繰越処理
  概要   : 在庫期間繰越として、[品目マスタLOC]を更新し，[品目在庫LOC履歴]を追加
           し，[サービス品目マスタLOC]を更新し、[サービス品目在庫LOC履歴]を追加
           し，最後に[会社コード処理グループ]を更新する。その後ろに、「月末在庫
           退避処理」の呼出しを追加する。
  名前   : C_H1303Q
  履歴   :
    yyyy-mm-dd  Changed for Soln 15592  to Include Transfer Order Type
                Transactions for fiscal Period Roll
		yyyy-mm-dd  soln 24809
    2010-05-25  CR)ISHIGURO  カスタマイズ(IVPENDU)  V1.001
*******************************************************************************/

  -- 在庫期間繰越処理
  PROCEDURE main(
    p_ccn               IN  ccn.ccn%TYPE,
    p_tg_seq            IN  ccn_tg.ccn_tg_seq%TYPE,
    p_secure_beg_date   IN  ccn_tg.secure_beg_date%TYPE,
    p_secure_end_date   IN  ccn_tg.secure_end_date%TYPE);

END C_H1303Q;
/

CREATE OR REPLACE PACKAGE BODY C_H1303Q IS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H1303Q'; -- プログラムID

  -- グローバル変数
  tr                    gdef.transequrectype;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 在庫期間繰越処理
  概要   :
  名前   : main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_tg_seq          : IN  処理グループSEQ
    p_secure_beg_date : IN  入力可能開始日付
    p_secure_end_date : IN  入力可能終了日付
*******************************************************************************/
PROCEDURE main(
  p_ccn               IN  ccn.ccn%TYPE,
  p_tg_seq            IN  ccn_tg.ccn_tg_seq%TYPE,
  p_secure_beg_date   IN  ccn_tg.secure_beg_date%TYPE,
  p_secure_end_date   IN  ccn_tg.secure_end_date%TYPE)
IS

  CURSOR item_ml_cur IS
    SELECT *
      FROM item_ml
     WHERE ccn = p_ccn
       FOR UPDATE;

  CURSOR pcmlitem_cur IS
    SELECT *
      FROM pcmlitem
     WHERE ccn = p_ccn
       FOR UPDATE;

  old_ml                item_ml_cur%ROWTYPE;

  old_pcml              pcmlitem_cur%ROWTYPE;

  issi_num              NUMBER;
  issi_qty              NUMBER;
  issi_cons_num         NUMBER;
  issi_cons_qty         NUMBER;
  com_qty               NUMBER;
  ddem_num              NUMBER;
  ddem_qty              NUMBER;
  idem_num              NUMBER;
  idem_qty              NUMBER;
  msup_qty              NUMBER;
  psup_qty              NUMBER;
  prec_num              NUMBER;
  prec_qty              NUMBER;
  prec_cons_qty         NUMBER;
  mrec_num              NUMBER;
  mrec_qty              NUMBER;
  mrec_cons_qty         NUMBER;
  adj_qty               NUMBER;
  adj_inv_num           NUMBER;
  adj_inv_qty           NUMBER;
  adj_pi_num            NUMBER;
  adj_pi_qty            NUMBER;
  adj_cycl_num          NUMBER;
  adj_cycl_qty          NUMBER;
  xferml_qty            NUMBER;
  xferml_xto_num        NUMBER;
  xferml_xto_qty        NUMBER;
  xferml_xfr_num        NUMBER;
  xferml_xfr_qty        NUMBER;
  issp_qty              NUMBER;
  issp_num              NUMBER;
  issp_cons_num         NUMBER;
  issp_cons_qty         NUMBER;
  scp_num               NUMBER;
  scp_qty               NUMBER;
  scp_inv_qty           NUMBER;

  /* soln 15592  start */
  xfr_to_qty            NUMBER;
  xfr_to_xto_num        NUMBER;
  xfr_to_xto_qty        NUMBER;
  xfr_to_xfr_num        NUMBER;
  xfr_to_xfr_qty        NUMBER;
  lv_tr_adj             NUMBER;
  /* soln 15592  end */

  ccn_tg_row            ccn_tg%ROWTYPE;
  lv_end_date           ccn_cal.per1_end_date%TYPE;
  lv_period_end_date    ccn_cal.per1_end_date%TYPE;
  lv_total_periods      ccn_cal.periods%TYPE;

  lv_beg_per_date       ccn_cal.per1_end_date%TYPE;
  lv_end_per_date       ccn_cal.per1_end_date%TYPE;

  -- 2010-05-25 cr)ishiguro add-start v1.001
  lv_this_month         VARCHAR2(6);
  -- 2010-05-25 cr)ishiguro add-end

BEGIN

  GLOGIC.transequ(tr);
  lv_tr_adj := tr.g_adj;

  SELECT *
    INTO ccn_tg_row
    FROM ccn_tg
   WHERE ccn        = p_ccn
     AND ccn_tg_seq = p_tg_seq
     FOR UPDATE;

  SELECT DECODE(ccn_tg_row.next_period,
           1, per1_end_date,
           2, per2_end_date,
           3, per3_end_date,
           4, per4_end_date,
           5, per5_end_date,
           6, per6_end_date,
           7, per7_end_date,
           8, per8_end_date,
           9, per9_end_date,
          10, per10_end_date,
          11, per11_end_date,
          12, per12_end_date,
          13, per13_end_date,
          14, per14_end_date,
          15, per15_end_date,
          16, per16_end_date,
          17, per17_end_date,
          18, per18_end_date),
         DECODE(ccn_tg_row.period + 1,
           1, per1_end_date,
           2, per2_end_date,
           3, per3_end_date,
           4, per4_end_date,
           5, per5_end_date,
           6, per6_end_date,
           7, per7_end_date,
           8, per8_end_date,
           9, per9_end_date,
          10, per10_end_date,
          11, per11_end_date,
          12, per12_end_date,
          13, per13_end_date,
          14, per14_end_date,
          15, per15_end_date,
          16, per16_end_date,
          17, per17_end_date,
          18, per18_end_date),
         periods
    INTO lv_end_date,
         lv_period_end_date,
         lv_total_periods
    FROM ccn_cal
   WHERE ccn          = p_ccn
     AND ccn_cal_year = LPAD(ccn_tg_row.next_year, 4);

  lv_beg_per_date := ccn_tg_row.beg_date;
  lv_end_per_date := ccn_tg_row.end_date;

  IF ccn_tg_row.period = ccn_tg_row.next_period
    AND ccn_tg_row.year = ccn_tg_row.next_year
  THEN

    IF lv_total_periods != ccn_tg_row.next_period THEN

      ccn_tg_row.period   := ccn_tg_row.period + 1;
      ccn_tg_row.beg_date := ccn_tg_row.end_date + 1;
      ccn_tg_row.end_date := lv_period_end_date;

    ELSE

      ccn_tg_row.period := 1;
      ccn_tg_row.year   := ccn_tg_row.year + 1;

      SELECT beg_date,
             per1_end_date
        INTO ccn_tg_row.beg_date,
             ccn_tg_row.end_date
        FROM ccn_cal
       WHERE ccn          = p_ccn
         AND ccn_cal_year = LPAD(ccn_tg_row.next_year + 1, 4);

    END IF;

  END IF;

  DELETE iloc_his
   WHERE ccn               = p_ccn
     AND iloc_his_cal_year = LPAD(ccn_tg_row.next_year, 4)
     AND iloc_his_period   = LPAD(ccn_tg_row.next_period, 2, '0');

  DELETE pchis
   WHERE ccn            = p_ccn
     AND pchis_cal_year = LPAD(ccn_tg_row.next_year, 4)
     AND pchis_period   = LPAD(ccn_tg_row.next_period, 2, '0');

  FOR new_ml IN item_ml_cur LOOP

    old_ml := new_ml;

    SELECT NVL(SUM(DECODE(source, tr.g_issi, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_issi, qty, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_issi || 'Y', 1, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_issi || 'Y', qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_com, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_ddem, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_ddem, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_idem, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_idem, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_msup, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_psup, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_prec, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_prec, qty, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_prec || 'Y', qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_mrec, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_mrec, qty, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_mrec || 'Y', qty, 0)), 0),
           NVL(SUM(DECODE(source, lv_tr_adj, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_inv, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_inv, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_pi, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_pi, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_cycl, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_adj || '-' || tr.g_cycl, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_xferml, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_xferml || '-' || tr.g_xto, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_xferml || '-' || tr.g_xto, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_xferml || '-' || tr.g_xfr, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_xferml || '-' || tr.g_xfr, qty, 0)), 0),
           /* start soln 15592  */
           SUM(NVL(DECODE(source, tr.g_xfer_to, qty, 0), 0)),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.G_XFER_TO || '-' || tr.g_xto, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.G_XFER_TO || '-' || tr.g_xto, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.G_XFER_TO || '-' || tr.g_xfr, 1, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.G_XFER_TO || '-' || tr.g_xfr, qty, 0)), 0),
           /* end soln 15592  */
           NVL(SUM(DECODE(source, tr.g_issp, qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_issp, 1, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_issp || 'Y', 1, 0)), 0),
           NVL(SUM(DECODE(source || consumable, tr.g_issp || 'Y', qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_scp, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_scp, qty, 0)), 0),
           NVL(SUM(DECODE(source || '-' || source_qual, tr.g_scp || '-' || tr.g_inv, qty, 0)), 0)
      INTO issi_num,
           issi_qty,
           issi_cons_num,
           issi_cons_qty,
           com_qty,
           ddem_num,
           ddem_qty,
           idem_num,
           idem_qty,
           msup_qty,
           psup_qty,
           prec_num,
           prec_qty,
           prec_cons_qty,
           mrec_num,
           mrec_qty,
           mrec_cons_qty,
           adj_qty,
           adj_inv_num,
           adj_inv_qty,
           adj_pi_num,
           adj_pi_qty,
           adj_cycl_num,
           adj_cycl_qty,
           xferml_qty,
           xferml_xto_num,
           xferml_xto_qty,
           xferml_xfr_num,
           xferml_xfr_qty,
           /* soln 15592 start  */
           xfr_to_qty,
           xfr_to_xto_num,
           xfr_to_xto_qty,
           xfr_to_xfr_num,
           xfr_to_xfr_qty,
           /* soln 15592  end */
           issp_qty,
           issp_num,
           issp_cons_num,
           issp_cons_qty,
           scp_num,
           scp_qty,
           scp_inv_qty
      FROM itrn_his
     WHERE ccn      = p_ccn
       AND mas_loc  = new_ml.mas_loc
       AND item     = new_ml.item
       AND revision = new_ml.revision
       AND itrn_his_date > lv_end_date;

    /* soln 15592 Add Transfer Order Details to  ML - ML Transfer Details */
    xferml_qty     := xferml_qty     + xfr_to_qty;
    xferml_xto_num := xferml_xto_num + xfr_to_xto_num;
    xferml_xto_qty := xferml_xto_qty + xfr_to_xto_qty;
    xferml_xfr_num := xferml_xfr_num + xfr_to_xfr_num;
    xferml_xfr_qty := xferml_xfr_qty + xfr_to_xfr_qty;

    old_ml.sum_oh_qty := old_ml.sum_oh_qty
                         + issi_qty
                         - prec_qty
                         - mrec_qty
                         - adj_qty
                         - xferml_xto_qty
                         + xferml_xfr_qty
                         + issp_qty
                         + scp_inv_qty;

    old_ml.per_ind_dem_issues  := old_ml.per_ind_dem_issues - issi_num;
    old_ml.per_ind_dem_iss_qty := old_ml.per_ind_dem_iss_qty - issi_qty;
    old_ml.ytd_ind_dem_issues  := old_ml.ytd_ind_dem_issues - issi_num;
    old_ml.ytd_ind_dem_iss_qty := old_ml.ytd_ind_dem_iss_qty - issi_qty;
    old_ml.ind_demands         := old_ml.ind_demands + issi_cons_num;
    old_ml.ind_dem_qty         := old_ml.ind_dem_qty + issi_cons_qty;
		/* soln 24809 */
		old_ml.ind_demands         := old_ml.ind_demands + xfr_to_xfr_num;
    old_ml.ind_dem_qty         := old_ml.ind_dem_qty + xfr_to_xfr_qty;
		/* endsoln 24809 */
    old_ml.sum_com_qty         := old_ml.sum_com_qty - com_qty;
    old_ml.dep_demands         := old_ml.dep_demands - ddem_num + issp_cons_num;
    old_ml.dep_dem_qty         := old_ml.dep_dem_qty - ddem_qty + issp_cons_qty;
    old_ml.ind_demands         := old_ml.ind_demands - idem_num;
    old_ml.ind_dem_qty         := old_ml.ind_dem_qty - idem_qty;
    old_ml.mfg_sup_qty         := old_ml.mfg_sup_qty - msup_qty + mrec_cons_qty;
    old_ml.pur_sup_qty         := old_ml.pur_sup_qty - psup_qty + prec_cons_qty;
    old_ml.per_pur_receipts    := old_ml.per_pur_receipts - prec_num;
    old_ml.per_pur_rec_qty     := old_ml.per_pur_rec_qty - prec_qty;
    old_ml.ytd_pur_receipts    := old_ml.ytd_pur_receipts - prec_num;
    old_ml.ytd_pur_rec_qty     := old_ml.ytd_pur_rec_qty - prec_qty;
    old_ml.per_mfg_receipts    := old_ml.per_mfg_receipts - mrec_num;
    old_ml.per_mfg_rec_qty     := old_ml.per_mfg_rec_qty - mrec_qty;
    old_ml.ytd_mfg_receipts    := old_ml.ytd_mfg_receipts - mrec_num;
    old_ml.ytd_mfg_rec_qty     := old_ml.ytd_mfg_rec_qty - mrec_qty;
    old_ml.per_adjusts         := old_ml.per_adjusts - adj_inv_num;
    old_ml.per_adj_qty         := old_ml.per_adj_qty - adj_inv_qty;
    old_ml.ytd_adjusts         := old_ml.ytd_adjusts - adj_inv_num;
    old_ml.ytd_adj_qty         := old_ml.ytd_adj_qty - adj_inv_qty;
    old_ml.per_pi_adjusts      := old_ml.per_pi_adjusts - adj_pi_num;
    old_ml.per_pi_adj_qty      := old_ml.per_pi_adj_qty - adj_pi_qty;
    old_ml.ytd_pi_adjusts      := old_ml.ytd_pi_adjusts - adj_pi_num;
    old_ml.ytd_pi_adj_qty      := old_ml.ytd_pi_adj_qty - adj_pi_qty;
    old_ml.per_cyc_adjusts     := old_ml.per_cyc_adjusts - adj_cycl_num;
    old_ml.per_cyc_adj_qty     := old_ml.per_cyc_adj_qty - adj_cycl_qty;
    old_ml.ytd_cyc_adjusts     := old_ml.ytd_cyc_adjusts - adj_cycl_num;
    old_ml.ytd_cyc_adj_qty     := old_ml.ytd_cyc_adj_qty - adj_cycl_qty;
    old_ml.per_xfer_ins        := old_ml.per_xfer_ins - xferml_xto_num;
    old_ml.per_xfer_in_qty     := old_ml.per_xfer_in_qty - xferml_xto_qty;
    old_ml.ytd_xfer_ins        := old_ml.ytd_xfer_ins - xferml_xto_num;
    old_ml.ytd_xfer_in_qty     := old_ml.ytd_xfer_in_qty - xferml_xto_qty;
    old_ml.per_xfer_outs       := old_ml.per_xfer_outs - xferml_xfr_num;
    old_ml.per_xfer_out_qty    := old_ml.per_xfer_out_qty - xferml_xfr_qty;
    old_ml.ytd_xfer_outs       := old_ml.ytd_xfer_outs - xferml_xfr_num;
    old_ml.ytd_xfer_out_qty    := old_ml.ytd_xfer_out_qty - xferml_xfr_qty;
    old_ml.per_dep_dem_issues  := old_ml.per_dep_dem_issues - issp_num;
    old_ml.per_dep_dem_iss_qty := old_ml.per_dep_dem_iss_qty - issp_qty;
    old_ml.ytd_dep_dem_issues  := old_ml.ytd_dep_dem_issues - issp_num;
    old_ml.ytd_dep_dem_iss_qty := old_ml.ytd_dep_dem_iss_qty - issp_qty;
    old_ml.per_scraps          := old_ml.per_scraps - scp_num;
    old_ml.per_scrap_qty       := old_ml.per_scrap_qty - scp_qty;
    old_ml.ytd_scraps          := old_ml.ytd_scraps - scp_num;
    old_ml.ytd_scrap_qty       := old_ml.ytd_scrap_qty - scp_qty;

    /* set new quantities */
    new_ml.beg_com_qty         := old_ml.sum_com_qty;
    new_ml.beg_dep_demands     := old_ml.dep_demands;
    new_ml.beg_dep_dem_qty     := old_ml.dep_dem_qty;
    new_ml.beg_ind_demands     := old_ml.ind_demands;
    new_ml.beg_ind_dem_qty     := old_ml.ind_dem_qty;
    new_ml.beg_mfg_sup_qty     := old_ml.mfg_sup_qty;
    new_ml.beg_pur_sup_qty     := old_ml.pur_sup_qty;
    new_ml.beg_oh_qty          := old_ml.sum_oh_qty ;
    new_ml.beg_resv_qty        := old_ml.sum_resv_qty;
    new_ml.per_adjusts         := new_ml.per_adjusts - old_ml.per_adjusts;
    new_ml.per_adj_qty         := new_ml.per_adj_qty - old_ml.per_adj_qty;
    new_ml.per_cyc_adjusts     := new_ml.per_cyc_adjusts - old_ml.per_cyc_adjusts;
    new_ml.per_cyc_adj_qty     := new_ml.per_cyc_adj_qty - old_ml.per_cyc_adj_qty;
    new_ml.per_dep_dem_issues  := new_ml.per_dep_dem_issues - old_ml.per_dep_dem_issues;
    new_ml.per_dep_dem_iss_qty := new_ml.per_dep_dem_iss_qty - old_ml.per_dep_dem_iss_qty;
    new_ml.per_ind_dem_iss_qty := new_ml.per_ind_dem_iss_qty - old_ml.per_ind_dem_iss_qty;
    new_ml.per_ind_dem_issues  := new_ml.per_ind_dem_issues - old_ml.per_ind_dem_issues;
    new_ml.per_mfg_receipts    := new_ml.per_mfg_receipts - old_ml.per_mfg_receipts;
    new_ml.per_mfg_rec_qty     := new_ml.per_mfg_rec_qty - old_ml.per_mfg_rec_qty;
    new_ml.per_pi_adjusts      := new_ml.per_pi_adjusts - old_ml.per_pi_adjusts;
    new_ml.per_pi_adj_qty      := new_ml.per_pi_adj_qty - old_ml.per_pi_adj_qty ;
    new_ml.per_pur_receipts    := new_ml.per_pur_receipts - old_ml.per_pur_receipts;
    new_ml.per_pur_rec_qty     := new_ml.per_pur_rec_qty - old_ml.per_pur_rec_qty;
    new_ml.per_scraps          := new_ml.per_scraps - old_ml.per_scraps;
    new_ml.per_scrap_qty       := new_ml.per_scrap_qty - old_ml.per_scrap_qty;
    new_ml.per_xfer_ins        := new_ml.per_xfer_ins - old_ml.per_xfer_ins;
    new_ml.per_xfer_in_qty     := new_ml.per_xfer_in_qty - old_ml.per_xfer_in_qty;
    new_ml.per_xfer_outs       := new_ml.per_xfer_outs - old_ml.per_xfer_outs;
    new_ml.per_xfer_out_qty    := new_ml.per_xfer_out_qty - old_ml.per_xfer_out_qty;
    new_ml.per_cycle_counts    := new_ml.per_cycle_counts - old_ml.per_cycle_counts;
    new_ml.per_pi_counts       := new_ml.per_pi_counts - old_ml.per_pi_counts;

    IF lv_total_periods = ccn_tg_row.next_period THEN

      new_ml.ytd_adjusts         := new_ml.ytd_adjusts - old_ml.ytd_adjusts;
      new_ml.ytd_adj_qty         := new_ml.ytd_adj_qty - old_ml.ytd_adj_qty;
      new_ml.ytd_cyc_adjusts     := new_ml.ytd_cyc_adjusts - old_ml.ytd_cyc_adjusts;
      new_ml.ytd_cyc_adj_qty     := new_ml.ytd_cyc_adj_qty - old_ml.ytd_cyc_adj_qty;
      new_ml.ytd_dep_dem_issues  := new_ml.ytd_dep_dem_issues - old_ml.ytd_dep_dem_issues;
      new_ml.ytd_dep_dem_iss_qty := new_ml.ytd_dep_dem_iss_qty - old_ml.ytd_dep_dem_iss_qty;
      new_ml.ytd_ind_dem_iss_qty := new_ml.ytd_ind_dem_iss_qty - old_ml.ytd_ind_dem_iss_qty;
      new_ml.ytd_ind_dem_issues  := new_ml.ytd_ind_dem_issues - old_ml.ytd_ind_dem_issues;
      new_ml.ytd_mfg_receipts    := new_ml.ytd_mfg_receipts - old_ml.ytd_mfg_receipts;
      new_ml.ytd_mfg_rec_qty     := new_ml.ytd_mfg_rec_qty - old_ml.ytd_mfg_rec_qty;
      new_ml.ytd_pi_adjusts      := new_ml.ytd_pi_adjusts - old_ml.ytd_pi_adjusts;
      new_ml.ytd_pi_adj_qty      := new_ml.ytd_pi_adj_qty - old_ml.ytd_pi_adj_qty;
      new_ml.ytd_pur_receipts    := new_ml.ytd_pur_receipts - old_ml.ytd_pur_receipts;
      new_ml.ytd_pur_rec_qty     := new_ml.ytd_pur_rec_qty - old_ml.ytd_pur_rec_qty;
      new_ml.ytd_scraps          := new_ml.ytd_scraps - old_ml.ytd_scraps;
      new_ml.ytd_scrap_qty       := new_ml.ytd_scrap_qty - old_ml.ytd_scrap_qty;
      new_ml.ytd_xfer_ins        := new_ml.ytd_xfer_ins - old_ml.ytd_xfer_ins;
      new_ml.ytd_xfer_in_qty     := new_ml.ytd_xfer_in_qty - old_ml.ytd_xfer_in_qty;
      new_ml.ytd_xfer_outs       := new_ml.ytd_xfer_outs - old_ml.ytd_xfer_outs;
      new_ml.ytd_xfer_out_qty    := new_ml.ytd_xfer_out_qty - old_ml.ytd_xfer_out_qty;
      new_ml.ytd_cycle_counts    := new_ml.ytd_cycle_counts - old_ml.ytd_cycle_counts;
      new_ml.ytd_pi_counts       := new_ml.ytd_pi_counts - old_ml.ytd_pi_counts;

    END IF;

    IF old_ml.per_adjusts = 0
      AND old_ml.per_cyc_adjusts = 0
      AND old_ml.per_dep_dem_issues = 0
      AND old_ml.per_ind_dem_issues = 0
      AND old_ml.per_mfg_receipts = 0
      AND old_ml.per_pi_adjusts = 0
      AND old_ml.per_pur_receipts = 0
      AND old_ml.per_scraps = 0
      AND old_ml.per_xfer_ins = 0
      AND old_ml.per_xfer_outs = 0
    THEN

      new_ml.inact_periods := new_ml.inact_periods + 1;

    ELSE

      new_ml.inact_periods := 0;

    END IF;

    old_ml.inact_periods := new_ml.inact_periods;

    UPDATE item_ml
       SET beg_com_qty         = new_ml.beg_com_qty,
           beg_dep_demands     = new_ml.beg_dep_demands,
           beg_dep_dem_qty     = new_ml.beg_dep_dem_qty,
           beg_ind_demands     = new_ml.beg_ind_demands,
           beg_ind_dem_qty     = new_ml.beg_ind_dem_qty,
           beg_mfg_sup_qty     = new_ml.beg_mfg_sup_qty,
           beg_pur_sup_qty     = new_ml.beg_pur_sup_qty,
           beg_oh_qty          = new_ml.beg_oh_qty ,
           beg_resv_qty        = new_ml.beg_resv_qty,
           per_adjusts         = new_ml.per_adjusts,
           per_adj_qty         = new_ml.per_adj_qty,
           per_cyc_adjusts     = new_ml.per_cyc_adjusts,
           per_cyc_adj_qty     = new_ml.per_cyc_adj_qty,
           per_dep_dem_issues  = new_ml.per_dep_dem_issues,
           per_dep_dem_iss_qty = new_ml.per_dep_dem_iss_qty,
           per_ind_dem_iss_qty = new_ml.per_ind_dem_iss_qty,
           per_ind_dem_issues  = new_ml.per_ind_dem_issues,
           per_mfg_receipts    = new_ml.per_mfg_receipts,
           per_mfg_rec_qty     = new_ml.per_mfg_rec_qty,
           per_pi_adjusts      = new_ml.per_pi_adjusts,
           per_pi_adj_qty      = new_ml.per_pi_adj_qty ,
           per_pur_receipts    = new_ml.per_pur_receipts,
           per_pur_rec_qty     = new_ml.per_pur_rec_qty,
           per_scraps          = new_ml.per_scraps,
           per_scrap_qty       = new_ml.per_scrap_qty,
           per_xfer_ins        = new_ml.per_xfer_ins,
           per_xfer_in_qty     = new_ml.per_xfer_in_qty,
           per_xfer_outs       = new_ml.per_xfer_outs,
           per_xfer_out_qty    = new_ml.per_xfer_out_qty,
           per_cycle_counts    = new_ml.per_cycle_counts,
           per_pi_counts       = new_ml.per_pi_counts,
           inact_periods       = new_ml.inact_periods,
           ytd_adjusts         = new_ml.ytd_adjusts,
           ytd_adj_qty         = new_ml.ytd_adj_qty,
           ytd_cyc_adjusts     = new_ml.ytd_cyc_adjusts,
           ytd_cyc_adj_qty     = new_ml.ytd_cyc_adj_qty,
           ytd_dep_dem_issues  = new_ml.ytd_dep_dem_issues,
           ytd_dep_dem_iss_qty = new_ml.ytd_dep_dem_iss_qty,
           ytd_ind_dem_iss_qty = new_ml.ytd_ind_dem_iss_qty,
           ytd_ind_dem_issues  = new_ml.ytd_ind_dem_issues,
           ytd_mfg_receipts    = new_ml.ytd_mfg_receipts,
           ytd_mfg_rec_qty     = new_ml.ytd_mfg_rec_qty,
           ytd_pi_adjusts      = new_ml.ytd_pi_adjusts,
           ytd_pi_adj_qty      = new_ml.ytd_pi_adj_qty,
           ytd_pur_receipts    = new_ml.ytd_pur_receipts,
           ytd_pur_rec_qty     = new_ml.ytd_pur_rec_qty,
           ytd_scraps          = new_ml.ytd_scraps,
           ytd_scrap_qty       = new_ml.ytd_scrap_qty,
           ytd_xfer_ins        = new_ml.ytd_xfer_ins,
           ytd_xfer_in_qty     = new_ml.ytd_xfer_in_qty,
           ytd_xfer_outs       = new_ml.ytd_xfer_outs,
           ytd_xfer_out_qty    = new_ml.ytd_xfer_out_qty,
           ytd_cycle_counts    = new_ml.ytd_cycle_counts,
           ytd_pi_counts       = new_ml.ytd_pi_counts
     WHERE CURRENT OF item_ml_cur;

    INSERT
      INTO iloc_his (
           ccn,
           mas_loc,
           item,
           revision,
           iloc_his_cal_year,
           iloc_his_period,
           beg_com_qty,
           beg_dep_demands,
           beg_dep_dem_qty,
           beg_ind_demands,
           beg_ind_dem_qty,
           beg_mfg_sup_qty,
           beg_oh_qty,
           beg_pur_sup_qty,
           sum_com_qty,
           dep_demands,
           dep_dem_qty,
           inact_periods,
           ind_demands,
           ind_dem_qty,
           mfg_sup_qty,
           sum_oh_qty,
           per_adjusts,
           per_adj_qty,
           per_cyc_adjusts,
           per_cyc_adj_qty,
           per_dep_dem_issues,
           per_dep_dem_iss_qty,
           per_ind_dem_issues,
           per_ind_dem_iss_qty,
           per_mfg_receipts,
           per_mfg_rec_qty,
           per_pi_adjusts,
           per_pi_adj_qty,
           per_pur_receipts,
           per_pur_rec_qty,
           per_scraps,
           per_scrap_qty,
           per_xfer_ins,
           per_xfer_in_qty,
           per_xfer_outs,
           per_xfer_out_qty,
           pur_sup_qty,
           ytd_adjusts,
           ytd_adj_qty,
           ytd_cyc_adjusts,
           ytd_cyc_adj_qty,
           ytd_dep_dem_issues,
           ytd_dep_dem_iss_qty,
           ytd_ind_dem_issues,
           ytd_ind_dem_iss_qty,
           ytd_mfg_receipts,
           ytd_mfg_rec_qty,
           ytd_pi_adjusts,
           ytd_pi_adj_qty,
           ytd_pur_receipts,
           ytd_pur_rec_qty,
           ytd_scraps,
           ytd_scrap_qty,
           ytd_xfer_ins,
           ytd_xfer_in_qty,
           ytd_xfer_outs,
           ytd_xfer_out_qty,
           cycle_count_date,
           physical_inventory_date,
           per_beg_date,
           per_end_date,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time,
           avg_cost,
           sum_nnet_qty,
           per_cycle_counts,
           ytd_cycle_counts,
           summ_item_qty,
           summ_item_cost1,
           summ_item_cost2,
           summ_item_cost3,
           summ_item_cost4,
           summ_item_cost5,
           summ_item_cost6,
           summ_item_cost7,
           summ_item_cost8,
           summ_item_cost9,
           summ_item_cost10,
           summ_item_cost11,
           summ_item_cost12,
           summ_item_cost13,
           summ_item_cost14,
           summ_item_cost15,
           summ_item_cost16,
           summ_item_cost17,
           summ_item_cost18,
           summ_item_cost19,
           summ_item_cost20,
           summ_item_cost21,
           summ_item_cost22,
           summ_item_cost23,
           summ_item_cost24,
           last_csth_seq,
           location,
           prim_fa_loc,
           per_pi_counts,
           ytd_pi_counts)
    VALUES (
           old_ml.ccn,
           old_ml.mas_loc,
           old_ml.item,
           old_ml.revision,
           LPAD(ccn_tg_row.next_year, 4),
           LPAD(ccn_tg_row.next_period, 2, '0'),
           old_ml.beg_com_qty,
           old_ml.beg_dep_demands,
           old_ml.beg_dep_dem_qty,
           old_ml.beg_ind_demands,
           old_ml.beg_ind_dem_qty,
           old_ml.beg_mfg_sup_qty,
           old_ml.beg_oh_qty,
           old_ml.beg_pur_sup_qty,
           old_ml.sum_com_qty,
           old_ml.dep_demands,
           old_ml.dep_dem_qty,
           old_ml.inact_periods,
           old_ml.ind_demands,
           old_ml.ind_dem_qty,
           old_ml.mfg_sup_qty,
           old_ml.sum_oh_qty,
           old_ml.per_adjusts,
           old_ml.per_adj_qty,
           old_ml.per_cyc_adjusts,
           old_ml.per_cyc_adj_qty,
           old_ml.per_dep_dem_issues,
           old_ml.per_dep_dem_iss_qty,
           old_ml.per_ind_dem_issues,
           old_ml.per_ind_dem_iss_qty,
           old_ml.per_mfg_receipts,
           old_ml.per_mfg_rec_qty,
           old_ml.per_pi_adjusts,
           old_ml.per_pi_adj_qty,
           old_ml.per_pur_receipts,
           old_ml.per_pur_rec_qty,
           old_ml.per_scraps,
           old_ml.per_scrap_qty,
           old_ml.per_xfer_ins,
           old_ml.per_xfer_in_qty,
           old_ml.per_xfer_outs,
           old_ml.per_xfer_out_qty,
           old_ml.pur_sup_qty,
           old_ml.ytd_adjusts,
           old_ml.ytd_adj_qty,
           old_ml.ytd_cyc_adjusts,
           old_ml.ytd_cyc_adj_qty,
           old_ml.ytd_dep_dem_issues,
           old_ml.ytd_dep_dem_iss_qty,
           old_ml.ytd_ind_dem_issues,
           old_ml.
           ytd_ind_dem_iss_qty,
           old_ml.ytd_mfg_receipts,
           old_ml.ytd_mfg_rec_qty,
           old_ml.ytd_pi_adjusts,
           old_ml.ytd_pi_adj_qty,
           old_ml.ytd_pur_receipts,
           old_ml.ytd_pur_rec_qty,
           old_ml.ytd_scraps,
           old_ml.
           ytd_scrap_qty,
           old_ml.ytd_xfer_ins,
           old_ml.ytd_xfer_in_qty,
           old_ml.ytd_xfer_outs,
           old_ml.ytd_xfer_out_qty,
           old_ml.cycle_count_date,
           old_ml.physical_inventory_date,
           /* ccn_tg_row.beg_date, ccn_tg_row.end_date, old_ml.user_alpha1, old_ml.user_alpha2, old_ml.user_alpha3, */
           lv_beg_per_date,
           lv_end_per_date,
           old_ml.user_alpha1,
           old_ml.user_alpha2,
           old_ml.user_alpha3,
           old_ml.user_num1,
           old_ml.user_num2,
           old_ml.user_num3,
           old_ml.user_date,
           old_ml.user_time,
           old_ml.avg_cost,
           old_ml.sum_nnet_qty,
           old_ml.per_cycle_counts,
           old_ml.ytd_cycle_counts,
           old_ml.summ_item_qty,
           old_ml.summ_item_cost1,
           old_ml.summ_item_cost2,
           old_ml.summ_item_cost3,
           old_ml.summ_item_cost4,
           old_ml.summ_item_cost5,
           old_ml.summ_item_cost6,
           old_ml.summ_item_cost7,
           old_ml.summ_item_cost8,
           old_ml.summ_item_cost9,
           old_ml.summ_item_cost10,
           old_ml.summ_item_cost11,
           old_ml.summ_item_cost12,
           old_ml.summ_item_cost13,
           old_ml.summ_item_cost14,
           old_ml.summ_item_cost15,
           old_ml.summ_item_cost16,
           old_ml.summ_item_cost17,
           old_ml.summ_item_cost18,
           old_ml.summ_item_cost19,
           old_ml.summ_item_cost20,
           old_ml.summ_item_cost21,
           old_ml.summ_item_cost22,
           old_ml.summ_item_cost23,
           old_ml.summ_item_cost24,
           old_ml.last_csth_seq,
           old_ml.location,
           old_ml.prim_fa_loc,
           old_ml.per_pi_counts,
           old_ml.ytd_pi_counts);

  END LOOP;

  FOR new_pcml IN pcmlitem_cur LOOP

    old_pcml := new_pcml;

    SELECT NVL(SUM(DECODE(source, tr.g_issi, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_issi, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_idem, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_idem, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_msup, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_psup, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_prec, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_prec, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_mrec, 1, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_mrec, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_issp, tran_qty, 0)), 0),
           NVL(SUM(DECODE(source, tr.g_issp, 1, 0)), 0)
      INTO issi_num,
           issi_qty,
           idem_num,
           idem_qty,
           msup_qty,
           psup_qty,
           prec_num,
           prec_qty,
           mrec_num,
           mrec_qty,
           issp_qty,
           issp_num
      FROM pcth
     WHERE ccn      = p_ccn
       AND mas_loc  = new_pcml.mas_loc
       AND svc_item = new_pcml.svc_item
       AND svc_rev  = new_pcml.svc_rev
       AND tran_date > lv_end_date;

    old_pcml.per_ind_dem_issues  := old_pcml.per_ind_dem_issues - issi_num;
    old_pcml.per_ind_dem_iss_qty := old_pcml.per_ind_dem_iss_qty - issi_qty;
    old_pcml.ytd_ind_dem_issues  := old_pcml.ytd_ind_dem_issues - issi_num;
    old_pcml.ytd_ind_dem_iss_qty := old_pcml.ytd_ind_dem_iss_qty - issi_qty;
    old_pcml.ind_demands         := old_pcml.ind_demands + issi_cons_num;
    old_pcml.ind_dem_qty         := old_pcml.ind_dem_qty + issi_cons_qty;
    old_pcml.ind_demands         := old_pcml.ind_demands - idem_num;
    old_pcml.ind_dem_qty         := old_pcml.ind_dem_qty - idem_qty;
    old_pcml.mfg_sup_qty         := old_pcml.mfg_sup_qty - msup_qty + mrec_cons_qty;
    old_pcml.pur_sup_qty         := old_pcml.pur_sup_qty - psup_qty + prec_cons_qty;
    old_pcml.per_pur_receipts    := old_pcml.per_pur_receipts - prec_num;
    old_pcml.per_pur_rec_qty     := old_pcml.per_pur_rec_qty - prec_qty;
    old_pcml.ytd_pur_receipts    := old_pcml.ytd_pur_receipts - prec_num;
    old_pcml.ytd_pur_rec_qty     := old_pcml.ytd_pur_rec_qty - prec_qty;
    old_pcml.per_mfg_receipts    := old_pcml.per_mfg_receipts - mrec_num;
    old_pcml.per_mfg_rec_qty     := old_pcml.per_mfg_rec_qty - mrec_qty;
    old_pcml.ytd_mfg_receipts    := old_pcml.ytd_mfg_receipts - mrec_num;
    old_pcml.ytd_mfg_rec_qty     := old_pcml.ytd_mfg_rec_qty - mrec_qty;
    old_pcml.per_dep_dem_issues  := old_pcml.per_dep_dem_issues - issp_num;
    old_pcml.per_dep_dem_iss_qty := old_pcml.per_dep_dem_iss_qty - issp_qty;
    old_pcml.ytd_dep_dem_issues  := old_pcml.ytd_dep_dem_issues - issp_num;
    old_pcml.ytd_dep_dem_iss_qty := old_pcml.ytd_dep_dem_iss_qty - issp_qty;

    /* set new quantities */
    new_pcml.beg_ind_demands     := old_pcml.ind_demands;
    new_pcml.beg_ind_dem_qty     := old_pcml.ind_dem_qty;
    new_pcml.beg_mfg_sup_qty     := old_pcml.mfg_sup_qty;
    new_pcml.beg_pur_sup_qty     := old_pcml.pur_sup_qty;
    new_pcml.per_ind_dem_iss_qty := new_pcml.per_ind_dem_iss_qty - old_pcml.per_ind_dem_iss_qty;
    new_pcml.per_ind_dem_issues  := new_pcml.per_ind_dem_issues - old_pcml.per_ind_dem_issues;
    new_pcml.per_mfg_receipts    := new_pcml.per_mfg_receipts - old_pcml.per_mfg_receipts;
    new_pcml.per_mfg_rec_qty     := new_pcml.per_mfg_rec_qty - old_pcml.per_mfg_rec_qty;
    new_pcml.per_pur_receipts    := new_pcml.per_pur_receipts - old_pcml.per_pur_receipts;
    new_pcml.per_pur_rec_qty     := new_pcml.per_pur_rec_qty - old_pcml.per_pur_rec_qty;

    IF lv_total_periods = ccn_tg_row.next_period THEN

      new_pcml.ytd_ind_dem_iss_qty := new_pcml.ytd_ind_dem_iss_qty - old_pcml.ytd_ind_dem_iss_qty;
      new_pcml.ytd_ind_dem_issues  := new_pcml.ytd_ind_dem_issues - old_pcml.ytd_ind_dem_issues;
      new_pcml.ytd_mfg_receipts    := new_pcml.ytd_mfg_receipts - old_pcml.ytd_mfg_receipts;
      new_pcml.ytd_mfg_rec_qty     := new_pcml.ytd_mfg_rec_qty - old_pcml.ytd_mfg_rec_qty;
      new_pcml.ytd_pur_receipts    := new_pcml.ytd_pur_receipts - old_pcml.ytd_pur_receipts;
      new_pcml.ytd_pur_rec_qty     := new_pcml.ytd_pur_rec_qty - old_pcml.ytd_pur_rec_qty;

    END IF;

    IF old_pcml.per_ind_dem_issues = 0
      AND old_pcml.per_mfg_receipts = 0
      AND old_pcml.per_pur_receipts = 0
    THEN

      new_pcml.inact_periods := new_pcml.inact_periods + 1;

    ELSE

      new_pcml.inact_periods := 0;

    END IF;

    old_pcml.inact_periods := new_pcml.inact_periods;

    UPDATE pcmlitem
       SET beg_ind_demands     = new_pcml.beg_ind_demands,
           beg_ind_dem_qty     = new_pcml.beg_ind_dem_qty,
           beg_mfg_sup_qty     = new_pcml.beg_mfg_sup_qty,
           beg_pur_sup_qty     = new_pcml.beg_pur_sup_qty,
           per_ind_dem_iss_qty = new_pcml.per_ind_dem_iss_qty,
           per_ind_dem_issues  = new_pcml.per_ind_dem_issues,
           per_mfg_receipts    = new_pcml.per_mfg_receipts,
           per_mfg_rec_qty     = new_pcml.per_mfg_rec_qty,
           per_pur_receipts    = new_pcml.per_pur_receipts,
           per_pur_rec_qty     = new_pcml.per_pur_rec_qty,
           inact_periods       = new_pcml.inact_periods,
           ytd_ind_dem_iss_qty = new_pcml.ytd_ind_dem_iss_qty,
           ytd_ind_dem_issues  = new_pcml.ytd_ind_dem_issues,
           ytd_mfg_receipts    = new_pcml.ytd_mfg_receipts,
           ytd_mfg_rec_qty     = new_pcml.ytd_mfg_rec_qty,
           ytd_pur_receipts    = new_pcml.ytd_pur_receipts,
           ytd_pur_rec_qty     = new_pcml.ytd_pur_rec_qty
     WHERE CURRENT OF pcmlitem_cur;

    INSERT
      INTO pchis (
           ccn,
           mas_loc,
           svc_item,
           svc_rev,
           pchis_cal_year,
           pchis_period,
           beg_ind_demands,
           beg_ind_dem_qty,
           beg_mfg_sup_qty,
           beg_pur_sup_qty,
           dep_dem_qty,
           ind_demands,
           ind_dem_qty,
           mfg_sup_qty,
           per_mfg_receipts,
           per_mfg_rec_qty,
           per_pur_receipts,
           per_pur_rec_qty,
           per_xfer_in_qty,
           per_xfer_out_qty,
           pur_sup_qty,
           ytd_ind_dem_issues,
           ytd_ind_dem_iss_qty,
           ytd_mfg_receipts,
           ytd_mfg_rec_qty,
           ytd_pur_receipts,
           ytd_pur_rec_qty,
           per_beg_date,
           per_end_date,
           avg_cost,
           summ_item_qty,
           summ_item_cost1,
           summ_item_cost2,
           summ_item_cost3,
           summ_item_cost4,
           summ_item_cost5,
           summ_item_cost6,
           summ_item_cost7,
           summ_item_cost8,
           summ_item_cost9,
           summ_item_cost10,
           summ_item_cost11,
           summ_item_cost12,
           summ_item_cost13,
           summ_item_cost14,
           summ_item_cost15,
           summ_item_cost16,
           summ_item_cost17,
           summ_item_cost18,
           summ_item_cost19,
           summ_item_cost20,
           summ_item_cost21,
           summ_item_cost22,
           summ_item_cost23,
           summ_item_cost24,
           last_csth_seq,
           per_dep_dem_iss_qty,
           per_ind_dem_issues,
           per_ind_dem_iss_qty,
           user_alpha1,
           user_alpha2,
           user_alpha3,
           user_num1,
           user_num2,
           user_num3,
           user_date,
           user_time)
    VALUES (
           old_pcml.ccn,
           old_pcml.mas_loc,
           old_pcml.svc_item,
           old_pcml.svc_rev,
           LPAD(ccn_tg_row.next_year, 4),
           LPAD(ccn_tg_row.next_period, 2, '0'),
           old_pcml.beg_ind_demands,
           old_pcml.beg_ind_dem_qty,
           old_pcml.beg_mfg_sup_qty,
           old_pcml.beg_pur_sup_qty,
           old_pcml.dep_dem_qty,
           old_pcml.ind_demands,
           old_pcml.ind_dem_qty,
           old_pcml.mfg_sup_qty,
           old_pcml.per_mfg_receipts,
           old_pcml.per_mfg_rec_qty,
           old_pcml.per_pur_receipts,
           old_pcml.per_pur_rec_qty,
           old_pcml.per_xfer_in_qty,
           old_pcml.per_xfer_out_qty,
           old_pcml.pur_sup_qty,
           old_pcml.ytd_ind_dem_issues,
           old_pcml.ytd_ind_dem_iss_qty,
           old_pcml.ytd_mfg_receipts,
           old_pcml.ytd_mfg_rec_qty,
           /* old_pcml.ytd_pur_receipts, old_pcml.ytd_pur_rec_qty, ccn_tg_row.beg_date, ccn_tg_row.end_date, */
           old_pcml.ytd_pur_receipts,
           old_pcml.ytd_pur_rec_qty,
           lv_beg_per_date,
           lv_end_per_date,
           old_pcml.avg_cost,
           old_pcml.summ_item_qty,
           old_pcml.summ_item_cost1,
           old_pcml.summ_item_cost2,
           old_pcml.summ_item_cost3,
           old_pcml.summ_item_cost4,
           old_pcml.summ_item_cost5,
           old_pcml.summ_item_cost6,
           old_pcml.summ_item_cost7,
           old_pcml.summ_item_cost8,
           old_pcml.summ_item_cost9,
           old_pcml.summ_item_cost10,
           old_pcml.summ_item_cost11,
           old_pcml.summ_item_cost12,
           old_pcml.summ_item_cost13,
           old_pcml.summ_item_cost14,
           old_pcml.summ_item_cost15,
           old_pcml.summ_item_cost16,
           old_pcml.summ_item_cost17,
           old_pcml.summ_item_cost18,
           old_pcml.summ_item_cost19,
           old_pcml.summ_item_cost20,
           old_pcml.summ_item_cost21,
           old_pcml.summ_item_cost22,
           old_pcml.summ_item_cost23,
           old_pcml.summ_item_cost24,
           old_pcml.csth_lastseq,
           old_pcml.per_dep_dem_iss_qty,
           old_pcml.per_ind_dem_issues,
           old_pcml.per_ind_dem_iss_qty,
           old_pcml.user_alpha1,
           old_pcml.user_alpha2,
           old_pcml.user_alpha3,
           old_pcml.user_num1,
           old_pcml.user_num2,
           old_pcml.user_num3,
           old_pcml.user_date,
           old_pcml.user_time);

  END LOOP;

  IF lv_total_periods = ccn_tg_row.next_period THEN

    ccn_tg_row.next_period := 1;
    ccn_tg_row.next_year   := ccn_tg_row.next_year + 1;

  ELSE

    ccn_tg_row.next_period := ccn_tg_row.next_period + 1;

  END IF;

  UPDATE ccn_tg
     SET period          = ccn_tg_row.period,
         beg_date        = ccn_tg_row.beg_date,
         end_date        = ccn_tg_row.end_date,
         year            = ccn_tg_row.year,
         next_period     = ccn_tg_row.next_period,
         next_year       = ccn_tg_row.next_year,
         secure_beg_date = p_secure_beg_date,
         secure_end_date = p_secure_end_date,
         -- 2010-06-10 cr)ishiguro add-start v1.001
         user_alpha1 =
           CASE
             WHEN TO_CHAR(ccn_tg_row.beg_date, 'MM') = '04' THEN
               TO_CHAR(ccn_tg_row.beg_date, 'YYYY')
             ELSE
               user_alpha1
           END,
         user_alpha2 = TO_CHAR(ccn_tg_row.beg_date, 'YYYYMM')
         -- 2010-06-10 cr)ishiguro add-end
   WHERE ccn        = p_ccn
     AND ccn_tg_seq = p_tg_seq
  -- 2010-06-10 cr)ishiguro add-start v1.001
  RETURNING user_alpha2 INTO lv_this_month;
  -- 2010-06-10 cr)ishiguro add-end

  -- 2010-05-25 cr)ishiguro add-start v1.001
  -- 前月月末在庫を算出し、[月末在庫]に退避
  C_H1304Q.pr_save_iv(p_ccn, lv_this_month);
  -- 2010-05-25 cr)ishiguro add-end

END main;

END C_H1303Q;
/

