CREATE OR REPLACE PACKAGE GLOVIA.C_F0901Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 購入実績単価算出バッチ
  概要   : [peve受入履歴]から、処理対象月の購入金額、受入数を取得し、品目単位に
           加重平均値による単価を算出する。
  名前   : C_F0901Q
  履歴   :
    2014-02-05  FW)ISHIGURO  新規作成  V1.001
    2014-03-10  FW)ISHIGURO  修正      V1.002
     1) 購買単価調達費内訳を単価に合わせるために、「／内訳合計×購買単価」で
        補正する。
     2) 処理対象年月ログ、処理件数ログを追加する。
    2014-03-31  FW)ISHIGURO  修正      V1.003
     － 外部呼出し口をFUNCTIONとし、正常時にゼロを、異常時に100を返すように変更
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_f0901q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_year_month        IN  VARCHAR2 DEFAULT NULL,
    p_mas_loc           IN  VARCHAR2 DEFAULT NULL,
    p_item              IN  VARCHAR2 DEFAULT NULL,
    p_revision          IN  VARCHAR2 DEFAULT NULL)
    RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc     CHAR(30);

END C_F0901Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F0901Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F0901Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;          -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;        -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';      -- YES（Glovia.com仕様）
  c_mas_loc_all             CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC: 全社
  c_reason_po_rec           CONSTANT VARCHAR2(4) := 'C101';   -- 理由コード: PO受入
  c_reason_hand_direct_div  CONSTANT VARCHAR2(4) := 'A101';   -- 理由コード: 手書受入（直材）
  c_reason_return           CONSTANT VARCHAR2(4) := 'A208';   -- 理由コード: 返品
  c_reason_price_dif_inc    CONSTANT VARCHAR2(4) := 'F001';   -- 理由コード: 値差（増）
  c_reason_price_dif_dec    CONSTANT VARCHAR2(4) := 'F002';   -- 理由コード: 値差（減）
  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- [peve受入履歴] 等から受入情報を検索するカーソル
  CURSOR cu_c205d_ex(
    x_ccn         VARCHAR2,
    x_year_month  VARCHAR2,
    x_mas_loc     VARCHAR2,
    x_item        VARCHAR2,
    x_revision    VARCHAR2)
  IS
    SELECT q2.ccn,
           q2.item,
           q2.revision,
           x_year_month AS year_month,
           q2.buy_um,
           q2.rec_qty,
           q2.rec_amt,
           q2.rec_amt / q2.rec_qty AS rec_unit_price,
           q2.mkt_rec_amt_dtl1 AS mkt_rec_amt_dtl1,
           q2.mkt_rec_amt_dtl2 AS mkt_rec_amt_dtl2,
           q2.mkt_rec_amt_dtl3 AS mkt_rec_amt_dtl3,
           q2.mkt_rec_amt_dtl4 AS mkt_rec_amt_dtl4,
           q2.mkt_rec_amt_dtl5 AS mkt_rec_amt_dtl5,
           q2.mkt_rec_amt_dtl6 AS mkt_rec_amt_dtl6,
           q2.mkt_rec_amt_dtl7 AS mkt_rec_amt_dtl7,
           q2.mkt_rec_amt_dtl8 AS mkt_rec_amt_dtl8,
           q2.mkt_rec_amt_dtl9 AS mkt_rec_amt_dtl9,
           q2.mkt_rec_amt_dtl10 AS mkt_rec_amt_dtl10,
           q2.mkt_rec_amt_dtl11 AS mkt_rec_amt_dtl11,
           q2.mkt_rec_amt_dtl12 AS mkt_rec_amt_dtl12,
           q2.mkt_rec_amt_dtl13 AS mkt_rec_amt_dtl13,
           q2.mkt_rec_amt_dtl14 AS mkt_rec_amt_dtl14,
           q2.mkt_rec_amt_dtl15 AS mkt_rec_amt_dtl15,
           q2.mkt_rec_amt_dtl16 AS mkt_rec_amt_dtl16,
           q2.mkt_rec_amt_dtl17 AS mkt_rec_amt_dtl17,
           q2.mkt_rec_amt_dtl18 AS mkt_rec_amt_dtl18,
           q2.mkt_rec_amt_dtl19 AS mkt_rec_amt_dtl19,
           q2.mkt_rec_amt_dtl20 AS mkt_rec_amt_dtl20,
           q2.mkt_rec_amt_dtl21 AS mkt_rec_amt_dtl21,
           q2.mkt_rec_amt_dtl22 AS mkt_rec_amt_dtl22,
           q2.mkt_rec_amt_dtl23 AS mkt_rec_amt_dtl23,
           q2.mkt_rec_amt_dtl24 AS mkt_rec_amt_dtl24,
           q2.mkt_rec_amt_dtl25 AS mkt_rec_amt_dtl25,
           q2.mkt_rec_amt_dtl26 AS mkt_rec_amt_dtl26,
           q2.mkt_rec_amt_dtl27 AS mkt_rec_amt_dtl27,
           q2.mkt_rec_amt_dtl28 AS mkt_rec_amt_dtl28,
           q2.mkt_rec_amt_dtl29 AS mkt_rec_amt_dtl29,
           q2.mkt_rec_amt_dtl30 AS mkt_rec_amt_dtl30,
           q2.dsc_rec_amt_dtl1 AS dsc_rec_amt_dtl1,
           q2.dsc_rec_amt_dtl2 AS dsc_rec_amt_dtl2,
           q2.dsc_rec_amt_dtl3 AS dsc_rec_amt_dtl3,
           q2.dsc_rec_amt_dtl4 AS dsc_rec_amt_dtl4,
           q2.dsc_rec_amt_dtl5 AS dsc_rec_amt_dtl5,
           q2.dsc_rec_amt_dtl6 AS dsc_rec_amt_dtl6,
           q2.dsc_rec_amt_dtl7 AS dsc_rec_amt_dtl7,
           q2.dsc_rec_amt_dtl8 AS dsc_rec_amt_dtl8,
           q2.dsc_rec_amt_dtl9 AS dsc_rec_amt_dtl9,
           q2.dsc_rec_amt_dtl10 AS dsc_rec_amt_dtl10,
           q2.dsc_rec_amt_dtl11 AS dsc_rec_amt_dtl11,
           q2.dsc_rec_amt_dtl12 AS dsc_rec_amt_dtl12,
           q2.dsc_rec_amt_dtl13 AS dsc_rec_amt_dtl13,
           q2.dsc_rec_amt_dtl14 AS dsc_rec_amt_dtl14,
           q2.dsc_rec_amt_dtl15 AS dsc_rec_amt_dtl15,
           q2.dsc_rec_amt_dtl16 AS dsc_rec_amt_dtl16,
           q2.dsc_rec_amt_dtl17 AS dsc_rec_amt_dtl17,
           q2.dsc_rec_amt_dtl18 AS dsc_rec_amt_dtl18,
           q2.dsc_rec_amt_dtl19 AS dsc_rec_amt_dtl19,
           q2.dsc_rec_amt_dtl20 AS dsc_rec_amt_dtl20,
           q2.dsc_rec_amt_dtl21 AS dsc_rec_amt_dtl21,
           q2.dsc_rec_amt_dtl22 AS dsc_rec_amt_dtl22,
           q2.dsc_rec_amt_dtl23 AS dsc_rec_amt_dtl23,
           q2.dsc_rec_amt_dtl24 AS dsc_rec_amt_dtl24,
           q2.dsc_rec_amt_dtl25 AS dsc_rec_amt_dtl25,
           q2.dsc_rec_amt_dtl26 AS dsc_rec_amt_dtl26,
           q2.dsc_rec_amt_dtl27 AS dsc_rec_amt_dtl27,
           q2.dsc_rec_amt_dtl28 AS dsc_rec_amt_dtl28,
           q2.dsc_rec_amt_dtl29 AS dsc_rec_amt_dtl29,
           q2.dsc_rec_amt_dtl30 AS dsc_rec_amt_dtl30,
           q2.sum_rec_amt_dtl1 AS sum_rec_amt_dtl1,
           q2.sum_rec_amt_dtl2 AS sum_rec_amt_dtl2,
           q2.sum_rec_amt_dtl3 AS sum_rec_amt_dtl3,
           q2.sum_rec_amt_dtl4 AS sum_rec_amt_dtl4,
           q2.sum_rec_amt_dtl5 AS sum_rec_amt_dtl5,
           q2.sum_rec_amt_dtl6 AS sum_rec_amt_dtl6,
           q2.sum_rec_amt_dtl7 AS sum_rec_amt_dtl7,
           q2.sum_rec_amt_dtl8 AS sum_rec_amt_dtl8,
           q2.sum_rec_amt_dtl9 AS sum_rec_amt_dtl9,
           q2.sum_rec_amt_dtl10 AS sum_rec_amt_dtl10,
           q2.sum_rec_amt_dtl11 AS sum_rec_amt_dtl11,
           q2.sum_rec_amt_dtl12 AS sum_rec_amt_dtl12,
           q2.sum_rec_amt_dtl13 AS sum_rec_amt_dtl13,
           q2.sum_rec_amt_dtl14 AS sum_rec_amt_dtl14,
           q2.sum_rec_amt_dtl15 AS sum_rec_amt_dtl15,
           q2.sum_rec_amt_dtl16 AS sum_rec_amt_dtl16,
           q2.sum_rec_amt_dtl17 AS sum_rec_amt_dtl17,
           q2.sum_rec_amt_dtl18 AS sum_rec_amt_dtl18,
           q2.sum_rec_amt_dtl19 AS sum_rec_amt_dtl19,
           q2.sum_rec_amt_dtl20 AS sum_rec_amt_dtl20,
           q2.sum_rec_amt_dtl21 AS sum_rec_amt_dtl21,
           q2.sum_rec_amt_dtl22 AS sum_rec_amt_dtl22,
           q2.sum_rec_amt_dtl23 AS sum_rec_amt_dtl23,
           q2.sum_rec_amt_dtl24 AS sum_rec_amt_dtl24,
           q2.sum_rec_amt_dtl25 AS sum_rec_amt_dtl25,
           q2.sum_rec_amt_dtl26 AS sum_rec_amt_dtl26,
           q2.sum_rec_amt_dtl27 AS sum_rec_amt_dtl27,
           q2.sum_rec_amt_dtl28 AS sum_rec_amt_dtl28,
           q2.sum_rec_amt_dtl29 AS sum_rec_amt_dtl29,
           q2.sum_rec_amt_dtl30 AS sum_rec_amt_dtl30,
           q2.mkt_rec_amt_dtl1 / q2.rec_qty AS mkt_rec_untprc_dtl1,
           q2.mkt_rec_amt_dtl2 / q2.rec_qty AS mkt_rec_untprc_dtl2,
           q2.mkt_rec_amt_dtl3 / q2.rec_qty AS mkt_rec_untprc_dtl3,
           q2.mkt_rec_amt_dtl4 / q2.rec_qty AS mkt_rec_untprc_dtl4,
           q2.mkt_rec_amt_dtl5 / q2.rec_qty AS mkt_rec_untprc_dtl5,
           q2.mkt_rec_amt_dtl6 / q2.rec_qty AS mkt_rec_untprc_dtl6,
           q2.mkt_rec_amt_dtl7 / q2.rec_qty AS mkt_rec_untprc_dtl7,
           q2.mkt_rec_amt_dtl8 / q2.rec_qty AS mkt_rec_untprc_dtl8,
           q2.mkt_rec_amt_dtl9 / q2.rec_qty AS mkt_rec_untprc_dtl9,
           q2.mkt_rec_amt_dtl10 / q2.rec_qty AS mkt_rec_untprc_dtl10,
           q2.mkt_rec_amt_dtl11 / q2.rec_qty AS mkt_rec_untprc_dtl11,
           q2.mkt_rec_amt_dtl12 / q2.rec_qty AS mkt_rec_untprc_dtl12,
           q2.mkt_rec_amt_dtl13 / q2.rec_qty AS mkt_rec_untprc_dtl13,
           q2.mkt_rec_amt_dtl14 / q2.rec_qty AS mkt_rec_untprc_dtl14,
           q2.mkt_rec_amt_dtl15 / q2.rec_qty AS mkt_rec_untprc_dtl15,
           q2.mkt_rec_amt_dtl16 / q2.rec_qty AS mkt_rec_untprc_dtl16,
           q2.mkt_rec_amt_dtl17 / q2.rec_qty AS mkt_rec_untprc_dtl17,
           q2.mkt_rec_amt_dtl18 / q2.rec_qty AS mkt_rec_untprc_dtl18,
           q2.mkt_rec_amt_dtl19 / q2.rec_qty AS mkt_rec_untprc_dtl19,
           q2.mkt_rec_amt_dtl20 / q2.rec_qty AS mkt_rec_untprc_dtl20,
           q2.mkt_rec_amt_dtl21 / q2.rec_qty AS mkt_rec_untprc_dtl21,
           q2.mkt_rec_amt_dtl22 / q2.rec_qty AS mkt_rec_untprc_dtl22,
           q2.mkt_rec_amt_dtl23 / q2.rec_qty AS mkt_rec_untprc_dtl23,
           q2.mkt_rec_amt_dtl24 / q2.rec_qty AS mkt_rec_untprc_dtl24,
           q2.mkt_rec_amt_dtl25 / q2.rec_qty AS mkt_rec_untprc_dtl25,
           q2.mkt_rec_amt_dtl26 / q2.rec_qty AS mkt_rec_untprc_dtl26,
           q2.mkt_rec_amt_dtl27 / q2.rec_qty AS mkt_rec_untprc_dtl27,
           q2.mkt_rec_amt_dtl28 / q2.rec_qty AS mkt_rec_untprc_dtl28,
           q2.mkt_rec_amt_dtl29 / q2.rec_qty AS mkt_rec_untprc_dtl29,
           q2.mkt_rec_amt_dtl30 / q2.rec_qty AS mkt_rec_untprc_dtl30,
           q2.dsc_rec_amt_dtl1 / q2.rec_qty  AS dsc_rec_untprc_dtl1,
           q2.dsc_rec_amt_dtl2 / q2.rec_qty AS dsc_rec_untprc_dtl2,
           q2.dsc_rec_amt_dtl3 / q2.rec_qty AS dsc_rec_untprc_dtl3,
           q2.dsc_rec_amt_dtl4 / q2.rec_qty AS dsc_rec_untprc_dtl4,
           q2.dsc_rec_amt_dtl5 / q2.rec_qty AS dsc_rec_untprc_dtl5,
           q2.dsc_rec_amt_dtl6 / q2.rec_qty AS dsc_rec_untprc_dtl6,
           q2.dsc_rec_amt_dtl7 / q2.rec_qty AS dsc_rec_untprc_dtl7,
           q2.dsc_rec_amt_dtl8 / q2.rec_qty AS dsc_rec_untprc_dtl8,
           q2.dsc_rec_amt_dtl9 / q2.rec_qty AS dsc_rec_untprc_dtl9,
           q2.dsc_rec_amt_dtl10 / q2.rec_qty AS dsc_rec_untprc_dtl10,
           q2.dsc_rec_amt_dtl11 / q2.rec_qty AS dsc_rec_untprc_dtl11,
           q2.dsc_rec_amt_dtl12 / q2.rec_qty AS dsc_rec_untprc_dtl12,
           q2.dsc_rec_amt_dtl13 / q2.rec_qty AS dsc_rec_untprc_dtl13,
           q2.dsc_rec_amt_dtl14 / q2.rec_qty AS dsc_rec_untprc_dtl14,
           q2.dsc_rec_amt_dtl15 / q2.rec_qty AS dsc_rec_untprc_dtl15,
           q2.dsc_rec_amt_dtl16 / q2.rec_qty AS dsc_rec_untprc_dtl16,
           q2.dsc_rec_amt_dtl17 / q2.rec_qty AS dsc_rec_untprc_dtl17,
           q2.dsc_rec_amt_dtl18 / q2.rec_qty AS dsc_rec_untprc_dtl18,
           q2.dsc_rec_amt_dtl19 / q2.rec_qty AS dsc_rec_untprc_dtl19,
           q2.dsc_rec_amt_dtl20 / q2.rec_qty AS dsc_rec_untprc_dtl20,
           q2.dsc_rec_amt_dtl21 / q2.rec_qty AS dsc_rec_untprc_dtl21,
           q2.dsc_rec_amt_dtl22 / q2.rec_qty AS dsc_rec_untprc_dtl22,
           q2.dsc_rec_amt_dtl23 / q2.rec_qty AS dsc_rec_untprc_dtl23,
           q2.dsc_rec_amt_dtl24 / q2.rec_qty AS dsc_rec_untprc_dtl24,
           q2.dsc_rec_amt_dtl25 / q2.rec_qty AS dsc_rec_untprc_dtl25,
           q2.dsc_rec_amt_dtl26 / q2.rec_qty AS dsc_rec_untprc_dtl26,
           q2.dsc_rec_amt_dtl27 / q2.rec_qty AS dsc_rec_untprc_dtl27,
           q2.dsc_rec_amt_dtl28 / q2.rec_qty AS dsc_rec_untprc_dtl28,
           q2.dsc_rec_amt_dtl29 / q2.rec_qty AS dsc_rec_untprc_dtl29,
           q2.dsc_rec_amt_dtl30 / q2.rec_qty AS dsc_rec_untprc_dtl30,
           q2.sum_rec_amt_dtl1 / q2.rec_qty AS sum_rec_untprc_dtl1,
           q2.sum_rec_amt_dtl2 / q2.rec_qty AS sum_rec_untprc_dtl2,
           q2.sum_rec_amt_dtl3 / q2.rec_qty AS sum_rec_untprc_dtl3,
           q2.sum_rec_amt_dtl4 / q2.rec_qty AS sum_rec_untprc_dtl4,
           q2.sum_rec_amt_dtl5 / q2.rec_qty AS sum_rec_untprc_dtl5,
           q2.sum_rec_amt_dtl6 / q2.rec_qty AS sum_rec_untprc_dtl6,
           q2.sum_rec_amt_dtl7 / q2.rec_qty AS sum_rec_untprc_dtl7,
           q2.sum_rec_amt_dtl8 / q2.rec_qty AS sum_rec_untprc_dtl8,
           q2.sum_rec_amt_dtl9 / q2.rec_qty AS sum_rec_untprc_dtl9,
           q2.sum_rec_amt_dtl10 / q2.rec_qty AS sum_rec_untprc_dtl10,
           q2.sum_rec_amt_dtl11 / q2.rec_qty AS sum_rec_untprc_dtl11,
           q2.sum_rec_amt_dtl12 / q2.rec_qty AS sum_rec_untprc_dtl12,
           q2.sum_rec_amt_dtl13 / q2.rec_qty AS sum_rec_untprc_dtl13,
           q2.sum_rec_amt_dtl14 / q2.rec_qty AS sum_rec_untprc_dtl14,
           q2.sum_rec_amt_dtl15 / q2.rec_qty AS sum_rec_untprc_dtl15,
           q2.sum_rec_amt_dtl16 / q2.rec_qty AS sum_rec_untprc_dtl16,
           q2.sum_rec_amt_dtl17 / q2.rec_qty AS sum_rec_untprc_dtl17,
           q2.sum_rec_amt_dtl18 / q2.rec_qty AS sum_rec_untprc_dtl18,
           q2.sum_rec_amt_dtl19 / q2.rec_qty AS sum_rec_untprc_dtl19,
           q2.sum_rec_amt_dtl20 / q2.rec_qty AS sum_rec_untprc_dtl20,
           q2.sum_rec_amt_dtl21 / q2.rec_qty AS sum_rec_untprc_dtl21,
           q2.sum_rec_amt_dtl22 / q2.rec_qty AS sum_rec_untprc_dtl22,
           q2.sum_rec_amt_dtl23 / q2.rec_qty AS sum_rec_untprc_dtl23,
           q2.sum_rec_amt_dtl24 / q2.rec_qty AS sum_rec_untprc_dtl24,
           q2.sum_rec_amt_dtl25 / q2.rec_qty AS sum_rec_untprc_dtl25,
           q2.sum_rec_amt_dtl26 / q2.rec_qty AS sum_rec_untprc_dtl26,
           q2.sum_rec_amt_dtl27 / q2.rec_qty AS sum_rec_untprc_dtl27,
           q2.sum_rec_amt_dtl28 / q2.rec_qty AS sum_rec_untprc_dtl28,
           q2.sum_rec_amt_dtl29 / q2.rec_qty AS sum_rec_untprc_dtl29,
           q2.sum_rec_amt_dtl30 / q2.rec_qty AS sum_rec_untprc_dtl30
      FROM (
             SELECT q.ccn,
                    q.item,
                    q.revision,
                    q.buy_um,
                    SUM(q.rec_qty) AS rec_qty,
                    SUM(q.rec_amt) AS rec_amt,
                    NVL(SUM(c3.mkt_untprc_dtl1 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl1,
                    NVL(SUM(c3.mkt_untprc_dtl2 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl2,
                    NVL(SUM(c3.mkt_untprc_dtl3 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl3,
                    NVL(SUM(c3.mkt_untprc_dtl4 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl4,
                    NVL(SUM(c3.mkt_untprc_dtl5 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl5,
                    NVL(SUM(c3.mkt_untprc_dtl6 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl6,
                    NVL(SUM(c3.mkt_untprc_dtl7 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl7,
                    NVL(SUM(c3.mkt_untprc_dtl8 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl8,
                    NVL(SUM(c3.mkt_untprc_dtl9 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl9,
                    NVL(SUM(c3.mkt_untprc_dtl10 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl10,
                    NVL(SUM(c3.mkt_untprc_dtl11 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl11,
                    NVL(SUM(c3.mkt_untprc_dtl12 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl12,
                    NVL(SUM(c3.mkt_untprc_dtl13 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl13,
                    NVL(SUM(c3.mkt_untprc_dtl14 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl14,
                    NVL(SUM(c3.mkt_untprc_dtl15 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl15,
                    NVL(SUM(c3.mkt_untprc_dtl16 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl16,
                    NVL(SUM(c3.mkt_untprc_dtl17 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl17,
                    NVL(SUM(c3.mkt_untprc_dtl18 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl18,
                    NVL(SUM(c3.mkt_untprc_dtl19 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl19,
                    NVL(SUM(c3.mkt_untprc_dtl20 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl20,
                    NVL(SUM(c3.mkt_untprc_dtl21 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl21,
                    NVL(SUM(c3.mkt_untprc_dtl22 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl22,
                    NVL(SUM(c3.mkt_untprc_dtl23 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl23,
                    NVL(SUM(c3.mkt_untprc_dtl24 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl24,
                    NVL(SUM(c3.mkt_untprc_dtl25 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl25,
                    NVL(SUM(c3.mkt_untprc_dtl26 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl26,
                    NVL(SUM(c3.mkt_untprc_dtl27 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl27,
                    NVL(SUM(c3.mkt_untprc_dtl28 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl28,
                    NVL(SUM(c3.mkt_untprc_dtl29 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl29,
                    NVL(SUM(c3.mkt_untprc_dtl30 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS mkt_rec_amt_dtl30,
                    NVL(SUM(c3.dsc_untprc_dtl1 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl1,
                    NVL(SUM(c3.dsc_untprc_dtl2 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl2,
                    NVL(SUM(c3.dsc_untprc_dtl3 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl3,
                    NVL(SUM(c3.dsc_untprc_dtl4 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl4,
                    NVL(SUM(c3.dsc_untprc_dtl5 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl5,
                    NVL(SUM(c3.dsc_untprc_dtl6 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl6,
                    NVL(SUM(c3.dsc_untprc_dtl7 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl7,
                    NVL(SUM(c3.dsc_untprc_dtl8 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl8,
                    NVL(SUM(c3.dsc_untprc_dtl9 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl9,
                    NVL(SUM(c3.dsc_untprc_dtl10 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl10,
                    NVL(SUM(c3.dsc_untprc_dtl11 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl11,
                    NVL(SUM(c3.dsc_untprc_dtl12 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl12,
                    NVL(SUM(c3.dsc_untprc_dtl13 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl13,
                    NVL(SUM(c3.dsc_untprc_dtl14 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl14,
                    NVL(SUM(c3.dsc_untprc_dtl15 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl15,
                    NVL(SUM(c3.dsc_untprc_dtl16 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl16,
                    NVL(SUM(c3.dsc_untprc_dtl17 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl17,
                    NVL(SUM(c3.dsc_untprc_dtl18 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl18,
                    NVL(SUM(c3.dsc_untprc_dtl19 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl19,
                    NVL(SUM(c3.dsc_untprc_dtl20 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl20,
                    NVL(SUM(c3.dsc_untprc_dtl21 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl21,
                    NVL(SUM(c3.dsc_untprc_dtl22 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl22,
                    NVL(SUM(c3.dsc_untprc_dtl23 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl23,
                    NVL(SUM(NVL(c3.dsc_untprc_dtl24, 1) * q.rec_qty / NVL(c3.sum_untprc_dtl30, 1) * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl24,
                    NVL(SUM(c3.dsc_untprc_dtl25 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl25,
                    NVL(SUM(c3.dsc_untprc_dtl26 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl26,
                    NVL(SUM(c3.dsc_untprc_dtl27 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl27,
                    NVL(SUM(c3.dsc_untprc_dtl28 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl28,
                    NVL(SUM(c3.dsc_untprc_dtl29 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl29,
                    NVL(SUM(NVL(c3.dsc_untprc_dtl30, 1) * q.rec_qty / NVL(c3.sum_untprc_dtl30, 1) * q.buy_unit_price), 0)
                      AS dsc_rec_amt_dtl30,
                    NVL(SUM(c3.sum_untprc_dtl1 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl1,
                    NVL(SUM(c3.sum_untprc_dtl2 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl2,
                    NVL(SUM(c3.sum_untprc_dtl3 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl3,
                    NVL(SUM(c3.sum_untprc_dtl4 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl4,
                    NVL(SUM(c3.sum_untprc_dtl5 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl5,
                    NVL(SUM(c3.sum_untprc_dtl6 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl6,
                    NVL(SUM(c3.sum_untprc_dtl7 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl7,
                    NVL(SUM(c3.sum_untprc_dtl8 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl8,
                    NVL(SUM(c3.sum_untprc_dtl9 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl9,
                    NVL(SUM(c3.sum_untprc_dtl10 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl10,
                    NVL(SUM(c3.sum_untprc_dtl11 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl11,
                    NVL(SUM(c3.sum_untprc_dtl12 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl12,
                    NVL(SUM(c3.sum_untprc_dtl13 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl13,
                    NVL(SUM(c3.sum_untprc_dtl14 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl14,
                    NVL(SUM(c3.sum_untprc_dtl15 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl15,
                    NVL(SUM(c3.sum_untprc_dtl16 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl16,
                    NVL(SUM(c3.sum_untprc_dtl17 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl17,
                    NVL(SUM(c3.sum_untprc_dtl18 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl18,
                    NVL(SUM(c3.sum_untprc_dtl19 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl19,
                    NVL(SUM(c3.sum_untprc_dtl20 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl20,
                    NVL(SUM(c3.sum_untprc_dtl21 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl21,
                    NVL(SUM(c3.sum_untprc_dtl22 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl22,
                    NVL(SUM(c3.sum_untprc_dtl23 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl23,
                    NVL(SUM(NVL(c3.sum_untprc_dtl24, 1) * q.rec_qty / NVL(c3.sum_untprc_dtl30, 1) * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl24,
                    NVL(SUM(c3.sum_untprc_dtl25 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl25,
                    NVL(SUM(c3.sum_untprc_dtl26 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl26,
                    NVL(SUM(c3.sum_untprc_dtl27 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl27,
                    NVL(SUM(c3.sum_untprc_dtl28 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl28,
                    NVL(SUM(c3.sum_untprc_dtl29 * q.rec_qty / c3.sum_untprc_dtl30 * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl29,
                    NVL(SUM(NVL(c3.sum_untprc_dtl30, 1) * q.rec_qty / NVL(c3.sum_untprc_dtl30, 1) * q.buy_unit_price), 0)
                      AS sum_rec_amt_dtl30
               FROM (
                      SELECT c.ccn,
                             c.mas_loc,
                             c.item,
                             c.revision,
                             c.reason,
                             c.vendor,
                             c.pur_loc,
                             c.buy_um,
                             c.buy_unit_price,
                             CASE
                               WHEN c.reason IN (c_reason_return, c_reason_price_dif_dec) THEN
                                 c.buy_qty * -1
                               ELSE
                                 c.buy_qty
                             END AS rec_qty,
                             CASE
                               WHEN c.reason IN (c_reason_return, c_reason_price_dif_dec) THEN
                                 c.buy_amt * -1
                               ELSE
                                 c.buy_amt
                             END AS rec_amt,
                             (
                               SELECT MAX(c2.effbeg_date)
                                 FROM c_c111d c2
                                WHERE c2.ccn      = c.ccn
                                  AND c2.item     = c.item
                                  AND c2.revision = c.revision
                                  AND c2.vendor   = c.vendor
                                  AND c2.pur_loc  = c.pur_loc
                                  AND c2.effbeg_date <=
                                        CASE
                                          WHEN c.reason = c_reason_po_rec THEN
                                            (
                                              SELECT p.reqd_date
                                                FROM po p
                                               WHERE p.pur_ccn = c.ccn
                                                 AND p.po_num  = c.order_num
                                                 AND p.po_line = c.order_line
                                            )
                                          ELSE
                                            c.rec_date
                                        END
                             ) AS effbeg_date
                        FROM c_c205d c
                       WHERE c.ccn = x_ccn
                         AND ( c.mas_loc = x_mas_loc OR x_mas_loc = c_mas_loc_all )
                         AND c.item     = NVL(x_item, c.item)
                         AND c.revision = NVL(x_revision, c.revision)
                         AND TO_CHAR(TRUNC(c.rec_date, 'MONTH'), 'YYYYMM') = x_year_month
                         AND c.reason IN (
                               c_reason_po_rec,
                               c_reason_hand_direct_div,
                               c_reason_return,
                               c_reason_price_dif_inc,
                               c_reason_price_dif_dec)
                         AND EXISTS (
                               SELECT *
                                 FROM c_a105d a
                                WHERE a.ccn        = c.ccn
                                  AND a.item       = c.item
                                  AND a.revision   = c.revision
                                  AND a.direct_div = c_glovia_yes)
                    ) q
               LEFT JOIN c_c111d c3
                      ON c3.ccn         = q.ccn
                     AND c3.item        = q.item
                     AND c3.revision    = q.revision
                     AND c3.vendor      = q.vendor
                     AND c3.pur_loc     = q.pur_loc
                     AND c3.effbeg_date = q.effbeg_date
              GROUP BY q.ccn,
                       q.item,
                       q.revision,
                       q.buy_um
           ) q2
     WHERE q2.rec_qty > 0
     ORDER BY q2.item ASC,
              q2.revision ASC;

  -- グローバル変数定義
  g_log_file_name     VARCHAR2(256);            -- ログファイル名
  g_buffer            VARCHAR2(1024);           -- 作業領域

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（購入実績単価算出）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_year_month  IN  VARCHAR2,
    p_mas_loc     IN  VARCHAR2,
    p_item        IN  VARCHAR2,
    p_revision    IN  VARCHAR2,
    p_ret_code    OUT NUMBER);

  -- [受入実績集計] を削除
  PROCEDURE pr_delete_f202d(
    p_ccn         IN  c_f202d.ccn%TYPE,
    p_year_month  IN  c_f202d.year_month%TYPE,
    p_item        IN  c_f202d.item%TYPE,
    p_revision    IN  c_f202d.revision%TYPE);

  -- [受入実績集計（内訳）] を削除
  PROCEDURE pr_delete_f203d(
    p_ccn         IN  c_f203d.ccn%TYPE,
    p_year_month  IN  c_f203d.year_month%TYPE,
    p_item        IN  c_f203d.item%TYPE,
    p_revision    IN  c_f203d.revision%TYPE);

  -- [受入実績集計] を追加
  PROCEDURE pr_add_f202d(p_f202d IN cu_c205d_ex%ROWTYPE);

  -- [受入実績集計（内訳）] を追加
  PROCEDURE pr_add_f203d(p_f203d IN cu_c205d_ex%ROWTYPE);

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f0901q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_year_month       : IN  処理対象年月 (YYYYMM)（オプション。デフォールト値: NULL）
    p_mas_loc          : IN  マスタLOC（オプション。デフォールト値: NALL）
    p_item             : IN  品目（オプション。デフォールト値: NULL）
    p_revision         : IN  版数（オプション。デフォールト値: NULL）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_f0901q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_year_month        IN  VARCHAR2 DEFAULT NULL,
  p_mas_loc           IN  VARCHAR2 DEFAULT NULL,
  p_item              IN  VARCHAR2 DEFAULT NULL,
  p_revision          IN  VARCHAR2 DEFAULT NULL)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_f0901q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード、他）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  IF p_year_month IS NOT NULL THEN
    g_buffer := g_buffer || ', 処理対象年月[' || p_year_month || ']';
  END IF;
  IF p_mas_loc IS NOT NULL THEN
    g_buffer := g_buffer || ', マスタLOC[' || p_mas_loc || ']';
  END IF;
  IF p_item IS NOT NULL THEN
    g_buffer := g_buffer || ', 品目[' || p_item || ']';
  END IF;
  IF p_revision IS NOT NULL THEN
    g_buffer := g_buffer || ', 版数[' || p_revision || ']';
  END IF;
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（購入実績単価算出）
  pr_main(p_jobcode, p_ccn, p_year_month, p_mas_loc, p_item, p_revision, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_f0901q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 処理対象年月を決定し、[peve受入履歴]から処理対象月の購入金額、受入数
           を取得し、品番単位に加重平均値を算出する。また、調達費内訳についても
           同様に処理する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_mas_loc    : IN  マスタLOC
    p_item       : IN  品目
    p_revision   : IN  版数
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_year_month  IN  VARCHAR2,
  p_mas_loc     IN  VARCHAR2,
  p_item        IN  VARCHAR2,
  p_revision    IN  VARCHAR2,
  p_ret_code    OUT NUMBER)
IS

  v_year_month        VARCHAR2(6);              -- 作業用処理対象年月 (YYYYMM)
  v_mas_loc           c_c205d.mas_loc%TYPE;     -- 作業用マスタLOC
  v_add_count         NUMBER(6);                -- 追加件数
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 処理対象年月を設定
  IF p_year_month IS NULL THEN

    -- peve業務年月を取得、設定
    v_year_month := C_X9107Q.fn_get_peve_month(p_ccn);

    IF v_year_month = c_glovia_null_string THEN
      -- peve業務年月が取得できなかった場合

      -- 業務年月取得エラーログを出力
      g_buffer := '【エラー情報】[E0210] 業務年月の取得でエラーが発生しました。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      GOTO lb_error_exit;

    END IF;

  ELSE

    -- 処理対象年月を設定
    v_year_month := p_year_month;

  END IF;

  -- 処理対象年月ログを出力
  g_buffer := '【処理対象年月】' || substr(v_year_month, 1, 4) || '-' || substr(v_year_month, 5, 2);
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- マスタLOCを正規化（NULLのとき'ALL'に変換）
  v_mas_loc := NVL(p_mas_loc, c_mas_loc_all);

  -- 処理対象年月の [受入実績集計] を削除
  pr_delete_f202d(p_ccn, v_year_month, p_item, p_revision);

  -- 処理対象年月の [受入実績集計（内訳）] を削除
  pr_delete_f203d(p_ccn, v_year_month, p_item, p_revision);

  -- [peve受入履歴] 等から受入情報を抽出
  v_add_count := 0;
  FOR rec IN cu_c205d_ex(p_ccn, v_year_month, v_mas_loc, p_item, p_revision) LOOP

    -- [受入実績集計] を追加
    pr_add_f202d(rec);

    -- [受入実績集計（内訳）] を追加
    pr_add_f203d(rec);

    v_add_count := v_add_count + 1;

  END LOOP;

  COMMIT;

  -- 処理件数（追加件数）ログを出力
  g_buffer := '【追加件数】[受入実績集計] ' || TO_CHAR(v_add_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【追加件数】[受入実績集計（内訳）] ' || TO_CHAR(v_add_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

<<lb_error_exit>>
  ROLLBACK;

  --!★異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計] 削除
  概要   : 処理対象年月の [受入実績集計] を削除する。
  名前   : pr_delete_f202d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_item       : IN  品目
    p_revision   : IN  版数
*******************************************************************************/
PROCEDURE pr_delete_f202d(
  p_ccn         IN  c_f202d.ccn%TYPE,
  p_year_month  IN  c_f202d.year_month%TYPE,
  p_item        IN  c_f202d.item%TYPE,
  p_revision    IN  c_f202d.revision%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f202d';

  -- 処理対象年月の [受入実績集計] を削除
  DELETE
    FROM c_f202d f
   WHERE f.ccn        = p_ccn
     AND f.item       = NVL(p_item, f.item)
     AND f.revision   = NVL(p_revision, f.revision)
     AND f.year_month = p_year_month;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f202d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計（内訳）] 削除
  概要   : 処理対象年月の [受入実績集計（内訳）] を削除する。
  名前   : pr_delete_f203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_item       : IN  品目
    p_revision   : IN  版数
*******************************************************************************/
PROCEDURE pr_delete_f203d(
  p_ccn         IN  c_f203d.ccn%TYPE,
  p_year_month  IN  c_f203d.year_month%TYPE,
  p_item        IN  c_f203d.item%TYPE,
  p_revision    IN  c_f203d.revision%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_f203d';

  -- 処理対象年月の [受入実績集計（内訳）] を削除
  C_F0902Q.pr_delete_f203d(p_ccn, p_year_month, p_item, p_revision);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_f203d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計] 追加
  概要   : 処理対象年月の [受入実績集計] を１レコード追加する。
  名前   : pr_add_f202d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f202d : IN  [受入実績集計] レコード
*******************************************************************************/
PROCEDURE pr_add_f202d(p_f202d IN cu_c205d_ex%ROWTYPE) IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f202d';

  -- [受入実績集計] に１レコード追加
  INSERT
    INTO c_f202d (
         ccn,
         item,
         revision,
         year_month,
         buy_um,
         rec_qty,
         rec_amt,
         rec_unit_price,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         p_f202d.ccn,
         p_f202d.item,
         p_f202d.revision,
         p_f202d.year_month,
         p_f202d.buy_um,
         p_f202d.rec_qty,
         p_f202d.rec_amt,
         p_f202d.rec_unit_price,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         c_opr_bat);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f202d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [受入実績集計（内訳）] 追加
  概要   : 処理対象年月の [受入実績集計（内訳）] を１レコード追加する。
  名前   : pr_add_f203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_f203d : IN  [受入実績集計（内訳）] レコード
*******************************************************************************/
PROCEDURE pr_add_f203d(p_f203d IN cu_c205d_ex%ROWTYPE) IS

  v_f203d             c_f203d%rowtype;        -- [受入実績集計（内訳）]レコード
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_f203d';

  v_f203d.ccn                  := p_f203d.ccn;
  v_f203d.item                 := p_f203d.item;
  v_f203d.revision             := p_f203d.revision;
  v_f203d.year_month           := p_f203d.year_month;
  v_f203d.buy_um               := p_f203d.buy_um;
  v_f203d.rec_qty              := p_f203d.rec_qty;
  v_f203d.mkt_rec_amt_dtl1     := p_f203d.mkt_rec_amt_dtl1;
  v_f203d.mkt_rec_amt_dtl2     := p_f203d.mkt_rec_amt_dtl2;
  v_f203d.mkt_rec_amt_dtl3     := p_f203d.mkt_rec_amt_dtl3;
  v_f203d.mkt_rec_amt_dtl4     := p_f203d.mkt_rec_amt_dtl4;
  v_f203d.mkt_rec_amt_dtl5     := p_f203d.mkt_rec_amt_dtl5;
  v_f203d.mkt_rec_amt_dtl6     := p_f203d.mkt_rec_amt_dtl6;
  v_f203d.mkt_rec_amt_dtl7     := p_f203d.mkt_rec_amt_dtl7;
  v_f203d.mkt_rec_amt_dtl8     := p_f203d.mkt_rec_amt_dtl8;
  v_f203d.mkt_rec_amt_dtl9     := p_f203d.mkt_rec_amt_dtl9;
  v_f203d.mkt_rec_amt_dtl10    := p_f203d.mkt_rec_amt_dtl10;
  v_f203d.mkt_rec_amt_dtl11    := p_f203d.mkt_rec_amt_dtl11;
  v_f203d.mkt_rec_amt_dtl12    := p_f203d.mkt_rec_amt_dtl12;
  v_f203d.mkt_rec_amt_dtl13    := p_f203d.mkt_rec_amt_dtl13;
  v_f203d.mkt_rec_amt_dtl14    := p_f203d.mkt_rec_amt_dtl14;
  v_f203d.mkt_rec_amt_dtl15    := p_f203d.mkt_rec_amt_dtl15;
  v_f203d.mkt_rec_amt_dtl16    := p_f203d.mkt_rec_amt_dtl16;
  v_f203d.mkt_rec_amt_dtl17    := p_f203d.mkt_rec_amt_dtl17;
  v_f203d.mkt_rec_amt_dtl18    := p_f203d.mkt_rec_amt_dtl18;
  v_f203d.mkt_rec_amt_dtl19    := p_f203d.mkt_rec_amt_dtl19;
  v_f203d.mkt_rec_amt_dtl20    := p_f203d.mkt_rec_amt_dtl20;
  v_f203d.mkt_rec_amt_dtl21    := p_f203d.mkt_rec_amt_dtl21;
  v_f203d.mkt_rec_amt_dtl22    := p_f203d.mkt_rec_amt_dtl22;
  v_f203d.mkt_rec_amt_dtl23    := p_f203d.mkt_rec_amt_dtl23;
  v_f203d.mkt_rec_amt_dtl24    := p_f203d.mkt_rec_amt_dtl24;
  v_f203d.mkt_rec_amt_dtl25    := p_f203d.mkt_rec_amt_dtl25;
  v_f203d.mkt_rec_amt_dtl26    := p_f203d.mkt_rec_amt_dtl26;
  v_f203d.mkt_rec_amt_dtl27    := p_f203d.mkt_rec_amt_dtl27;
  v_f203d.mkt_rec_amt_dtl28    := p_f203d.mkt_rec_amt_dtl28;
  v_f203d.mkt_rec_amt_dtl29    := p_f203d.mkt_rec_amt_dtl29;
  v_f203d.mkt_rec_amt_dtl30    := p_f203d.mkt_rec_amt_dtl30;
  v_f203d.dsc_rec_amt_dtl1     := p_f203d.dsc_rec_amt_dtl1;
  v_f203d.dsc_rec_amt_dtl2     := p_f203d.dsc_rec_amt_dtl2;
  v_f203d.dsc_rec_amt_dtl3     := p_f203d.dsc_rec_amt_dtl3;
  v_f203d.dsc_rec_amt_dtl4     := p_f203d.dsc_rec_amt_dtl4;
  v_f203d.dsc_rec_amt_dtl5     := p_f203d.dsc_rec_amt_dtl5;
  v_f203d.dsc_rec_amt_dtl6     := p_f203d.dsc_rec_amt_dtl6;
  v_f203d.dsc_rec_amt_dtl7     := p_f203d.dsc_rec_amt_dtl7;
  v_f203d.dsc_rec_amt_dtl8     := p_f203d.dsc_rec_amt_dtl8;
  v_f203d.dsc_rec_amt_dtl9     := p_f203d.dsc_rec_amt_dtl9;
  v_f203d.dsc_rec_amt_dtl10    := p_f203d.dsc_rec_amt_dtl10;
  v_f203d.dsc_rec_amt_dtl11    := p_f203d.dsc_rec_amt_dtl11;
  v_f203d.dsc_rec_amt_dtl12    := p_f203d.dsc_rec_amt_dtl12;
  v_f203d.dsc_rec_amt_dtl13    := p_f203d.dsc_rec_amt_dtl13;
  v_f203d.dsc_rec_amt_dtl14    := p_f203d.dsc_rec_amt_dtl14;
  v_f203d.dsc_rec_amt_dtl15    := p_f203d.dsc_rec_amt_dtl15;
  v_f203d.dsc_rec_amt_dtl16    := p_f203d.dsc_rec_amt_dtl16;
  v_f203d.dsc_rec_amt_dtl17    := p_f203d.dsc_rec_amt_dtl17;
  v_f203d.dsc_rec_amt_dtl18    := p_f203d.dsc_rec_amt_dtl18;
  v_f203d.dsc_rec_amt_dtl19    := p_f203d.dsc_rec_amt_dtl19;
  v_f203d.dsc_rec_amt_dtl20    := p_f203d.dsc_rec_amt_dtl20;
  v_f203d.dsc_rec_amt_dtl21    := p_f203d.dsc_rec_amt_dtl21;
  v_f203d.dsc_rec_amt_dtl22    := p_f203d.dsc_rec_amt_dtl22;
  v_f203d.dsc_rec_amt_dtl23    := p_f203d.dsc_rec_amt_dtl23;
  v_f203d.dsc_rec_amt_dtl24    := p_f203d.dsc_rec_amt_dtl24;
  v_f203d.dsc_rec_amt_dtl25    := p_f203d.dsc_rec_amt_dtl25;
  v_f203d.dsc_rec_amt_dtl26    := p_f203d.dsc_rec_amt_dtl26;
  v_f203d.dsc_rec_amt_dtl27    := p_f203d.dsc_rec_amt_dtl27;
  v_f203d.dsc_rec_amt_dtl28    := p_f203d.dsc_rec_amt_dtl28;
  v_f203d.dsc_rec_amt_dtl29    := p_f203d.dsc_rec_amt_dtl29;
  v_f203d.dsc_rec_amt_dtl30    := p_f203d.dsc_rec_amt_dtl30;
  v_f203d.sum_rec_amt_dtl1     := p_f203d.sum_rec_amt_dtl1;
  v_f203d.sum_rec_amt_dtl2     := p_f203d.sum_rec_amt_dtl2;
  v_f203d.sum_rec_amt_dtl3     := p_f203d.sum_rec_amt_dtl3;
  v_f203d.sum_rec_amt_dtl4     := p_f203d.sum_rec_amt_dtl4;
  v_f203d.sum_rec_amt_dtl5     := p_f203d.sum_rec_amt_dtl5;
  v_f203d.sum_rec_amt_dtl6     := p_f203d.sum_rec_amt_dtl6;
  v_f203d.sum_rec_amt_dtl7     := p_f203d.sum_rec_amt_dtl7;
  v_f203d.sum_rec_amt_dtl8     := p_f203d.sum_rec_amt_dtl8;
  v_f203d.sum_rec_amt_dtl9     := p_f203d.sum_rec_amt_dtl9;
  v_f203d.sum_rec_amt_dtl10    := p_f203d.sum_rec_amt_dtl10;
  v_f203d.sum_rec_amt_dtl11    := p_f203d.sum_rec_amt_dtl11;
  v_f203d.sum_rec_amt_dtl12    := p_f203d.sum_rec_amt_dtl12;
  v_f203d.sum_rec_amt_dtl13    := p_f203d.sum_rec_amt_dtl13;
  v_f203d.sum_rec_amt_dtl14    := p_f203d.sum_rec_amt_dtl14;
  v_f203d.sum_rec_amt_dtl15    := p_f203d.sum_rec_amt_dtl15;
  v_f203d.sum_rec_amt_dtl16    := p_f203d.sum_rec_amt_dtl16;
  v_f203d.sum_rec_amt_dtl17    := p_f203d.sum_rec_amt_dtl17;
  v_f203d.sum_rec_amt_dtl18    := p_f203d.sum_rec_amt_dtl18;
  v_f203d.sum_rec_amt_dtl19    := p_f203d.sum_rec_amt_dtl19;
  v_f203d.sum_rec_amt_dtl20    := p_f203d.sum_rec_amt_dtl20;
  v_f203d.sum_rec_amt_dtl21    := p_f203d.sum_rec_amt_dtl21;
  v_f203d.sum_rec_amt_dtl22    := p_f203d.sum_rec_amt_dtl22;
  v_f203d.sum_rec_amt_dtl23    := p_f203d.sum_rec_amt_dtl23;
  v_f203d.sum_rec_amt_dtl24    := p_f203d.sum_rec_amt_dtl24;
  v_f203d.sum_rec_amt_dtl25    := p_f203d.sum_rec_amt_dtl25;
  v_f203d.sum_rec_amt_dtl26    := p_f203d.sum_rec_amt_dtl26;
  v_f203d.sum_rec_amt_dtl27    := p_f203d.sum_rec_amt_dtl27;
  v_f203d.sum_rec_amt_dtl28    := p_f203d.sum_rec_amt_dtl28;
  v_f203d.sum_rec_amt_dtl29    := p_f203d.sum_rec_amt_dtl29;
  v_f203d.sum_rec_amt_dtl30    := p_f203d.sum_rec_amt_dtl30;
  v_f203d.mkt_rec_untprc_dtl1  := p_f203d.mkt_rec_untprc_dtl1;
  v_f203d.mkt_rec_untprc_dtl2  := p_f203d.mkt_rec_untprc_dtl2;
  v_f203d.mkt_rec_untprc_dtl3  := p_f203d.mkt_rec_untprc_dtl3;
  v_f203d.mkt_rec_untprc_dtl4  := p_f203d.mkt_rec_untprc_dtl4;
  v_f203d.mkt_rec_untprc_dtl5  := p_f203d.mkt_rec_untprc_dtl5;
  v_f203d.mkt_rec_untprc_dtl6  := p_f203d.mkt_rec_untprc_dtl6;
  v_f203d.mkt_rec_untprc_dtl7  := p_f203d.mkt_rec_untprc_dtl7;
  v_f203d.mkt_rec_untprc_dtl8  := p_f203d.mkt_rec_untprc_dtl8;
  v_f203d.mkt_rec_untprc_dtl9  := p_f203d.mkt_rec_untprc_dtl9;
  v_f203d.mkt_rec_untprc_dtl10 := p_f203d.mkt_rec_untprc_dtl10;
  v_f203d.mkt_rec_untprc_dtl11 := p_f203d.mkt_rec_untprc_dtl11;
  v_f203d.mkt_rec_untprc_dtl12 := p_f203d.mkt_rec_untprc_dtl12;
  v_f203d.mkt_rec_untprc_dtl13 := p_f203d.mkt_rec_untprc_dtl13;
  v_f203d.mkt_rec_untprc_dtl14 := p_f203d.mkt_rec_untprc_dtl14;
  v_f203d.mkt_rec_untprc_dtl15 := p_f203d.mkt_rec_untprc_dtl15;
  v_f203d.mkt_rec_untprc_dtl16 := p_f203d.mkt_rec_untprc_dtl16;
  v_f203d.mkt_rec_untprc_dtl17 := p_f203d.mkt_rec_untprc_dtl17;
  v_f203d.mkt_rec_untprc_dtl18 := p_f203d.mkt_rec_untprc_dtl18;
  v_f203d.mkt_rec_untprc_dtl19 := p_f203d.mkt_rec_untprc_dtl19;
  v_f203d.mkt_rec_untprc_dtl20 := p_f203d.mkt_rec_untprc_dtl20;
  v_f203d.mkt_rec_untprc_dtl21 := p_f203d.mkt_rec_untprc_dtl21;
  v_f203d.mkt_rec_untprc_dtl22 := p_f203d.mkt_rec_untprc_dtl22;
  v_f203d.mkt_rec_untprc_dtl23 := p_f203d.mkt_rec_untprc_dtl23;
  v_f203d.mkt_rec_untprc_dtl24 := p_f203d.mkt_rec_untprc_dtl24;
  v_f203d.mkt_rec_untprc_dtl25 := p_f203d.mkt_rec_untprc_dtl25;
  v_f203d.mkt_rec_untprc_dtl26 := p_f203d.mkt_rec_untprc_dtl26;
  v_f203d.mkt_rec_untprc_dtl27 := p_f203d.mkt_rec_untprc_dtl27;
  v_f203d.mkt_rec_untprc_dtl28 := p_f203d.mkt_rec_untprc_dtl28;
  v_f203d.mkt_rec_untprc_dtl29 := p_f203d.mkt_rec_untprc_dtl29;
  v_f203d.mkt_rec_untprc_dtl30 := p_f203d.mkt_rec_untprc_dtl30;
  v_f203d.dsc_rec_untprc_dtl1  := p_f203d.dsc_rec_untprc_dtl1;
  v_f203d.dsc_rec_untprc_dtl2  := p_f203d.dsc_rec_untprc_dtl2;
  v_f203d.dsc_rec_untprc_dtl3  := p_f203d.dsc_rec_untprc_dtl3;
  v_f203d.dsc_rec_untprc_dtl4  := p_f203d.dsc_rec_untprc_dtl4;
  v_f203d.dsc_rec_untprc_dtl5  := p_f203d.dsc_rec_untprc_dtl5;
  v_f203d.dsc_rec_untprc_dtl6  := p_f203d.dsc_rec_untprc_dtl6;
  v_f203d.dsc_rec_untprc_dtl7  := p_f203d.dsc_rec_untprc_dtl7;
  v_f203d.dsc_rec_untprc_dtl8  := p_f203d.dsc_rec_untprc_dtl8;
  v_f203d.dsc_rec_untprc_dtl9  := p_f203d.dsc_rec_untprc_dtl9;
  v_f203d.dsc_rec_untprc_dtl10 := p_f203d.dsc_rec_untprc_dtl10;
  v_f203d.dsc_rec_untprc_dtl11 := p_f203d.dsc_rec_untprc_dtl11;
  v_f203d.dsc_rec_untprc_dtl12 := p_f203d.dsc_rec_untprc_dtl12;
  v_f203d.dsc_rec_untprc_dtl13 := p_f203d.dsc_rec_untprc_dtl13;
  v_f203d.dsc_rec_untprc_dtl14 := p_f203d.dsc_rec_untprc_dtl14;
  v_f203d.dsc_rec_untprc_dtl15 := p_f203d.dsc_rec_untprc_dtl15;
  v_f203d.dsc_rec_untprc_dtl16 := p_f203d.dsc_rec_untprc_dtl16;
  v_f203d.dsc_rec_untprc_dtl17 := p_f203d.dsc_rec_untprc_dtl17;
  v_f203d.dsc_rec_untprc_dtl18 := p_f203d.dsc_rec_untprc_dtl18;
  v_f203d.dsc_rec_untprc_dtl19 := p_f203d.dsc_rec_untprc_dtl19;
  v_f203d.dsc_rec_untprc_dtl20 := p_f203d.dsc_rec_untprc_dtl20;
  v_f203d.dsc_rec_untprc_dtl21 := p_f203d.dsc_rec_untprc_dtl21;
  v_f203d.dsc_rec_untprc_dtl22 := p_f203d.dsc_rec_untprc_dtl22;
  v_f203d.dsc_rec_untprc_dtl23 := p_f203d.dsc_rec_untprc_dtl23;
  v_f203d.dsc_rec_untprc_dtl24 := p_f203d.dsc_rec_untprc_dtl24;
  v_f203d.dsc_rec_untprc_dtl25 := p_f203d.dsc_rec_untprc_dtl25;
  v_f203d.dsc_rec_untprc_dtl26 := p_f203d.dsc_rec_untprc_dtl26;
  v_f203d.dsc_rec_untprc_dtl27 := p_f203d.dsc_rec_untprc_dtl27;
  v_f203d.dsc_rec_untprc_dtl28 := p_f203d.dsc_rec_untprc_dtl28;
  v_f203d.dsc_rec_untprc_dtl29 := p_f203d.dsc_rec_untprc_dtl29;
  v_f203d.dsc_rec_untprc_dtl30 := p_f203d.dsc_rec_untprc_dtl30;
  v_f203d.sum_rec_untprc_dtl1  := p_f203d.sum_rec_untprc_dtl1;
  v_f203d.sum_rec_untprc_dtl2  := p_f203d.sum_rec_untprc_dtl2;
  v_f203d.sum_rec_untprc_dtl3  := p_f203d.sum_rec_untprc_dtl3;
  v_f203d.sum_rec_untprc_dtl4  := p_f203d.sum_rec_untprc_dtl4;
  v_f203d.sum_rec_untprc_dtl5  := p_f203d.sum_rec_untprc_dtl5;
  v_f203d.sum_rec_untprc_dtl6  := p_f203d.sum_rec_untprc_dtl6;
  v_f203d.sum_rec_untprc_dtl7  := p_f203d.sum_rec_untprc_dtl7;
  v_f203d.sum_rec_untprc_dtl8  := p_f203d.sum_rec_untprc_dtl8;
  v_f203d.sum_rec_untprc_dtl9  := p_f203d.sum_rec_untprc_dtl9;
  v_f203d.sum_rec_untprc_dtl10 := p_f203d.sum_rec_untprc_dtl10;
  v_f203d.sum_rec_untprc_dtl11 := p_f203d.sum_rec_untprc_dtl11;
  v_f203d.sum_rec_untprc_dtl12 := p_f203d.sum_rec_untprc_dtl12;
  v_f203d.sum_rec_untprc_dtl13 := p_f203d.sum_rec_untprc_dtl13;
  v_f203d.sum_rec_untprc_dtl14 := p_f203d.sum_rec_untprc_dtl14;
  v_f203d.sum_rec_untprc_dtl15 := p_f203d.sum_rec_untprc_dtl15;
  v_f203d.sum_rec_untprc_dtl16 := p_f203d.sum_rec_untprc_dtl16;
  v_f203d.sum_rec_untprc_dtl17 := p_f203d.sum_rec_untprc_dtl17;
  v_f203d.sum_rec_untprc_dtl18 := p_f203d.sum_rec_untprc_dtl18;
  v_f203d.sum_rec_untprc_dtl19 := p_f203d.sum_rec_untprc_dtl19;
  v_f203d.sum_rec_untprc_dtl20 := p_f203d.sum_rec_untprc_dtl20;
  v_f203d.sum_rec_untprc_dtl21 := p_f203d.sum_rec_untprc_dtl21;
  v_f203d.sum_rec_untprc_dtl22 := p_f203d.sum_rec_untprc_dtl22;
  v_f203d.sum_rec_untprc_dtl23 := p_f203d.sum_rec_untprc_dtl23;
  v_f203d.sum_rec_untprc_dtl24 := p_f203d.sum_rec_untprc_dtl24;
  v_f203d.sum_rec_untprc_dtl25 := p_f203d.sum_rec_untprc_dtl25;
  v_f203d.sum_rec_untprc_dtl26 := p_f203d.sum_rec_untprc_dtl26;
  v_f203d.sum_rec_untprc_dtl27 := p_f203d.sum_rec_untprc_dtl27;
  v_f203d.sum_rec_untprc_dtl28 := p_f203d.sum_rec_untprc_dtl28;
  v_f203d.sum_rec_untprc_dtl29 := p_f203d.sum_rec_untprc_dtl29;
  v_f203d.sum_rec_untprc_dtl30 := p_f203d.sum_rec_untprc_dtl30;

  IF v_f203d.sum_rec_amt_dtl30 = 0 THEN
    -- 調達費内訳金額の合計値がゼロの場合

    -- 調達努力可能分のその他に全金額、全単価を設定
    v_f203d.dsc_rec_amt_dtl24    := p_f203d.rec_amt;
    v_f203d.dsc_rec_amt_dtl30    := p_f203d.rec_amt;
    v_f203d.sum_rec_amt_dtl24    := p_f203d.rec_amt;
    v_f203d.sum_rec_amt_dtl30    := p_f203d.rec_amt;
    v_f203d.dsc_rec_untprc_dtl24 := p_f203d.rec_unit_price;
    v_f203d.dsc_rec_untprc_dtl30 := p_f203d.rec_unit_price;
    v_f203d.sum_rec_untprc_dtl24 := p_f203d.rec_unit_price;
    v_f203d.sum_rec_untprc_dtl30 := p_f203d.rec_unit_price;

  END IF;

  -- [受入実績集計（内訳）] を追加
  C_F0902Q.pr_add_f203d(v_f203d);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_f203d;

END C_F0901Q;
/
