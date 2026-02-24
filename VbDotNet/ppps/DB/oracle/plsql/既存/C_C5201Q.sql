CREATE OR REPLACE PACKAGE C_C5201Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 顧客支給材料報告書集計
  概要   : 月末に顧客より支給された品目を支給報告書として作成する
  名前   : C_C5201Q
  履歴   :
    2010-04-09  CR)TAKEUCHI 新規作成  V1.001
*******************************************************************************/

  -- 顧客支給材料報告書集計
  PROCEDURE pr_c5201q_main(
    p_process_id              IN   VARCHAR2,
    p_ccn                     IN   VARCHAR2,
    p_provision_date          IN   VARCHAR2,
    p_ret_code                OUT  VARCHAR2,
    p_ret_dtl_code            OUT  VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;          -- 正常終了
  c_ret_code_error      CONSTANT NUMBER := -1;         -- 異常終了

END C_C5201Q;
/

CREATE OR REPLACE PACKAGE BODY C_C5201Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_C5201Q';

  --入出庫コード
  c_in_our_code_rv      CONSTANT NUMBER := 4;         -- 返品

  -- グローバル変数
  g_active_proc         VARCHAR2(30);                 -- 実行中プロシジャ名

PROCEDURE pr_insert_c_c303d(
  p_c303d   IN   c_c303d%ROWTYPE
);

FUNCTION fn_get_unitprice(
  p_ccn                 IN VARCHAR2
  ,p_item               IN VARCHAR2
  ,p_revision           IN VARCHAR2
  ,p_vendor             IN VARCHAR2
  ,p_pur_loc            IN VARCHAR2
  ,p_rec_date           IN DATE
) RETURN NUMBER;

PROCEDURE pr_main_proc(
  p_process_id              IN   VARCHAR2,
  p_ccn                     IN   VARCHAR2,
  p_provision_date          IN   VARCHAR2,
  p_ret_code                OUT  VARCHAR2,
  p_ret_dtl_code            OUT  VARCHAR2);


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 呼び出しメイン処理
  概要   : 引数のチェックをし、正常であれば、支給報告書作成メイン処理を
  　　　　 呼び出す。
  名前   : pr_c5201q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id            : IN   プロセスID
    p_ccn                   : IN   会社コード
    p_provision_date        : IN   支給年月
    p_ret_code              : OUT  処理結果
    p_ret_dtl_code          : OUT  処理結果詳細)
*******************************************************************************/
PROCEDURE pr_c5201q_main(
  p_process_id              IN   VARCHAR2,
  p_ccn                     IN   VARCHAR2,
  p_provision_date          IN   VARCHAR2,
  p_ret_code                OUT  VARCHAR2,
  p_ret_dtl_code            OUT  VARCHAR2)
IS
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

  v_dummy DATE;
BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_c5201q_main';

  -- 出力テーブルクリア
  DELETE FROM c_c303d WHERE process_id = p_process_id;


  -- 引数チェック(プロセスid)
  IF RTRIM(p_process_id) IS NULL THEN
    -- 戻り値設定(処理結果)
    p_ret_code := c_ret_code_error;
    p_ret_dtl_code := 'E0121';
    RETURN;
  END IF;

  -- 引数チェック(会社個コード)
  IF RTRIM(p_ccn) IS NULL THEN
    -- 戻り値設定(処理結果)
    p_ret_code := c_ret_code_error;
    p_ret_dtl_code := 'E0122';
    RETURN;
  END IF;

  -- 引数チェック(日付チェック)
  IF RTRIM(p_provision_date) IS NULL THEN
    -- 戻り値設定(処理結果)
    p_ret_code := c_ret_code_error;
    p_ret_dtl_code := 'E0123';
    RETURN;
  END IF;

  -- 引数チェック(日付不整合)
  BEGIN
    v_dummy := TO_DATE(p_provision_date || '01','YYYYMMDD');
  EXCEPTION
    WHEN OTHERS THEN
      p_ret_code := c_ret_code_error;
      p_ret_dtl_code := 'E0124';
      RETURN;
  END ;

  -- 報告書データ集計
  pr_main_proc(p_process_id
              ,p_ccn
              ,p_provision_date
              ,p_ret_code
              ,p_ret_dtl_code
              );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_c5201q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 顧客支給報告書データ作成メイン
  概要   : 顧客支給報告書のデータを作成する。
  名前   : pr_main_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id            : IN   プロセスID
    p_ccn                   : IN   会社コード
    p_provision_date        : IN   支給年月
    p_ret_code              : OUT  処理結果
    p_ret_dtl_code          : OUT  処理結果詳細)
*******************************************************************************/
PROCEDURE pr_main_proc(
  p_process_id              IN   VARCHAR2,
  p_ccn                     IN   VARCHAR2,
  p_provision_date          IN   VARCHAR2,
  p_ret_code                OUT  VARCHAR2,
  p_ret_dtl_code            OUT  VARCHAR2)
IS

  -- [peve受入履歴] 顧客支給品単価未決定エントリを検索
  CURSOR cur_c205d IS
    SELECT  a_c205d.ccn
           ,a_ccn.name ccn_name
           ,a_c205d.item
           ,a_c205d.revision
           ,a_item.gtc
           ,a_item.description
           ,a_c205d.vendor
           ,a_c205d.pur_loc
           ,a_venloc.name vendor_name
           ,a_c205d.rec_date
           ,a_c205d.buy_qty
           ,a_c205d.in_out_code
           ,a_a107d.cussup_payee
           ,a_a111d.cussup_payee_name
    FROM c_c205d a_c205d
      INNER JOIN itccnadd aItccadd
            ON  aItccadd.ccn            = a_c205d.ccn
            AND aItccadd.item           = a_c205d.item
            AND aItccadd.revision       = a_c205d.revision
            AND aItccadd.cust_supplied  = 'Y'

      INNER JOIN ccn a_ccn
            ON  a_ccn.ccn = a_c205d.ccn

      INNER JOIN item a_item
            ON  a_item.item     = a_c205d.item
            AND a_item.revision = a_c205d.revision

      INNER JOIN ven_loc a_venloc
            ON  a_venloc.vendor   = a_c205d.vendor
            AND a_venloc.ven_loc  = a_c205d.pur_loc

      LEFT OUTER JOIN c_a107d a_a107d
            ON  a_a107d.vendor  = a_venloc.vendor
            AND a_a107d.ven_loc = a_venloc.ven_loc

      LEFT OUTER JOIN c_a111d a_a111d
            ON  a_a107d.cussup_payee = a_a111d.cussup_payee

    WHERE a_c205d.ccn = p_ccn
    AND a_c205d.rec_date BETWEEN TO_DATE(p_provision_date || '01','YYYYMMDD') AND LAST_DAY(TO_DATE(p_provision_date || '01','YYYYMMDD'))
    ORDER BY
       a_c205d.ccn
      ,a_c205d.item
      ,a_c205d.revision
      ,a_c205d.vendor
      ,a_c205d.pur_loc
      ,a_c205d.rec_date;

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

  v_save_ccn              c_c205d.ccn%TYPE      := ' ';
  v_save_item             c_c205d.item%TYPE     := ' ';
  v_save_revision         c_c205d.revision%TYPE := ' ';
  v_save_vendor           c_c205d.vendor%TYPE   := ' ';
  v_save_pur_loc          c_c205d.pur_loc%TYPE  := ' ';

  v_sign                  NUMBER;
  v_c303d                 c_c303d%ROWTYPE;

  v_data_count            NUMBER := 0;
BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_main_proc';

  -- [peve受入履歴] 顧客支給報告書データ検索
  FOR rec IN cur_c205d LOOP

    -- キーブレイク処理
    IF rec.ccn != v_save_ccn
       OR rec.item != v_save_item
       OR rec.revision != v_save_revision
       OR rec.vendor != v_save_vendor
       OR rec.pur_loc != v_save_pur_loc  THEN

      -- データの書き出し(初回は除く)
      IF v_data_count > 0 THEN
        pr_insert_c_c303d(v_c303d);
      END IF;

      -- データ件数カウント
      v_data_count:= v_data_count + 1;

      -- ブレイクキー設定
      v_save_ccn := rec.ccn;
      v_save_item := rec.item;
      v_save_revision := rec.revision;
      v_save_vendor := rec.vendor;
      v_save_pur_loc := rec.pur_loc;

      -- 集計項目以外編集
      v_c303d.process_id           := p_process_id;
      v_c303d.ccn                  := rec.ccn;
      v_c303d.provision_date       := p_provision_date;
      v_c303d.provision_no         := v_data_count;
      v_c303d.ccn_name             := rec.ccn_name;
      v_c303d.gtc                  := rec.gtc;
      v_c303d.item                 := rec.item;
      v_c303d.revision             := rec.revision;
      v_c303d.item_description     := rec.description;
      v_c303d.vendor               := rec.vendor;
      v_c303d.pur_loc              := rec.pur_loc;
      v_c303d.vendor_name          := rec.vendor_name;
      v_c303d.cussup_payee         := rec.cussup_payee;
      v_c303d.cussup_payee_name    := rec.cussup_payee_name;
      v_c303d.buy_unit_price       := fn_get_unitprice(rec.ccn
                                                      ,rec.item
                                                      ,rec.revision
                                                      ,rec.vendor
                                                      ,rec.pur_loc
                                                      ,LAST_DAY(rec.rec_date)
                                                      );
      v_c303d.buy_qty1             := 0;
      v_c303d.buy_qty2             := 0;
      v_c303d.buy_qty3             := 0;
      v_c303d.buy_qty4             := 0;
      v_c303d.buy_qty5             := 0;
      v_c303d.buy_qty6             := 0;
      v_c303d.buy_qty7             := 0;
      v_c303d.buy_qty8             := 0;
      v_c303d.buy_qty9             := 0;
      v_c303d.buy_qty10             := 0;
      v_c303d.buy_qty11             := 0;
      v_c303d.buy_qty12             := 0;
      v_c303d.buy_qty13             := 0;
      v_c303d.buy_qty14             := 0;
      v_c303d.buy_qty15             := 0;
      v_c303d.buy_qty16             := 0;
      v_c303d.buy_qty17             := 0;
      v_c303d.buy_qty18             := 0;
      v_c303d.buy_qty19             := 0;
      v_c303d.buy_qty20             := 0;
      v_c303d.buy_qty21             := 0;
      v_c303d.buy_qty22             := 0;
      v_c303d.buy_qty23             := 0;
      v_c303d.buy_qty24             := 0;
      v_c303d.buy_qty25             := 0;
      v_c303d.buy_qty26             := 0;
      v_c303d.buy_qty27             := 0;
      v_c303d.buy_qty28             := 0;
      v_c303d.buy_qty29             := 0;
      v_c303d.buy_qty30             := 0;
      v_c303d.buy_qty31             := 0;
      v_c303d.buy_qty_total         := 0;
      v_c303d.buy_amt_total         := 0;

    END IF;

    -- 符号決定
    IF rec.in_out_code = c_in_our_code_rv THEN
      v_sign := -1;
    ELSE
      v_sign := 1;
    END IF;

    -- 数量加算
    CASE TO_CHAR(rec.rec_date,'DD')
    WHEN '01' THEN
      v_c303d.buy_qty1 := v_c303d.buy_qty1 + (rec.buy_qty * v_sign);
    WHEN '02' THEN
      v_c303d.buy_qty2 := v_c303d.buy_qty2 + (rec.buy_qty * v_sign);
    WHEN '03' THEN
      v_c303d.buy_qty3 := v_c303d.buy_qty3 + (rec.buy_qty * v_sign);
    WHEN '04' THEN
      v_c303d.buy_qty4 := v_c303d.buy_qty4 + (rec.buy_qty * v_sign);
    WHEN '05' THEN
      v_c303d.buy_qty5 := v_c303d.buy_qty5 + (rec.buy_qty * v_sign);
    WHEN '06' THEN
      v_c303d.buy_qty6 := v_c303d.buy_qty6 + (rec.buy_qty * v_sign);
    WHEN '07' THEN
      v_c303d.buy_qty7 := v_c303d.buy_qty7 + (rec.buy_qty * v_sign);
    WHEN '08' THEN
      v_c303d.buy_qty8 := v_c303d.buy_qty8 + (rec.buy_qty * v_sign);
    WHEN '09' THEN
      v_c303d.buy_qty9 := v_c303d.buy_qty9 + (rec.buy_qty * v_sign);
    WHEN '10' THEN
      v_c303d.buy_qty10 := v_c303d.buy_qty10 + (rec.buy_qty * v_sign);
    WHEN '11' THEN
      v_c303d.buy_qty11 := v_c303d.buy_qty11 + (rec.buy_qty * v_sign);
    WHEN '12' THEN
      v_c303d.buy_qty12 := v_c303d.buy_qty12 + (rec.buy_qty * v_sign);
    WHEN '13' THEN
      v_c303d.buy_qty13 := v_c303d.buy_qty13 + (rec.buy_qty * v_sign);
    WHEN '14' THEN
      v_c303d.buy_qty14 := v_c303d.buy_qty14 + (rec.buy_qty * v_sign);
    WHEN '15' THEN
      v_c303d.buy_qty15 := v_c303d.buy_qty15 + (rec.buy_qty * v_sign);
    WHEN '16' THEN
      v_c303d.buy_qty16 := v_c303d.buy_qty16 + (rec.buy_qty * v_sign);
    WHEN '17' THEN
      v_c303d.buy_qty17 := v_c303d.buy_qty17 + (rec.buy_qty * v_sign);
    WHEN '18' THEN
      v_c303d.buy_qty18 := v_c303d.buy_qty18 + (rec.buy_qty * v_sign);
    WHEN '19' THEN
      v_c303d.buy_qty19 := v_c303d.buy_qty19 + (rec.buy_qty * v_sign);
    WHEN '20' THEN
      v_c303d.buy_qty20 := v_c303d.buy_qty20 + (rec.buy_qty * v_sign);
    WHEN '21' THEN
      v_c303d.buy_qty21 := v_c303d.buy_qty21 + (rec.buy_qty * v_sign);
    WHEN '22' THEN
      v_c303d.buy_qty22 := v_c303d.buy_qty22 + (rec.buy_qty * v_sign);
    WHEN '23' THEN
      v_c303d.buy_qty23 := v_c303d.buy_qty23 + (rec.buy_qty * v_sign);
    WHEN '24' THEN
      v_c303d.buy_qty24 := v_c303d.buy_qty24 + (rec.buy_qty * v_sign);
    WHEN '25' THEN
      v_c303d.buy_qty25 := v_c303d.buy_qty25 + (rec.buy_qty * v_sign);
    WHEN '26' THEN
      v_c303d.buy_qty26 := v_c303d.buy_qty26 + (rec.buy_qty * v_sign);
    WHEN '27' THEN
      v_c303d.buy_qty27 := v_c303d.buy_qty27 + (rec.buy_qty * v_sign);
    WHEN '28' THEN
      v_c303d.buy_qty28 := v_c303d.buy_qty28 + (rec.buy_qty * v_sign);
    WHEN '29' THEN
      v_c303d.buy_qty29  := v_c303d.buy_qty29 + (rec.buy_qty * v_sign);
    WHEN '30' THEN
      v_c303d.buy_qty30 := v_c303d.buy_qty30 + (rec.buy_qty * v_sign);
    WHEN '31' THEN
      v_c303d.buy_qty31 := v_c303d.buy_qty31 + (rec.buy_qty * v_sign);
    END CASE;

    -- 数量合計
    v_c303d.buy_qty_total := v_c303d.buy_qty_total + (rec.buy_qty * v_sign);

    -- 金額合計
    IF v_c303d.buy_unit_price != 0 THEN
      v_c303d.buy_amt_total := v_c303d.buy_amt_total + TRUNC(((rec.buy_qty * v_sign) * v_c303d.buy_unit_price ) + (0.99999 * v_sign),0);
    END IF;

  END LOOP;

  -- 最終データ書込み
  IF v_data_count > 0 THEN
    pr_insert_c_c303d(v_c303d);
  END IF;

  -- 戻り値設定(処理結果)
  p_ret_code     := c_ret_code_ok;
  p_ret_dtl_code := ' ';

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_main_proc;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 購買単価取得
  概要   : 指定された条件の単価を取得する。
  名前   : fn_get_unitprice
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_item                : IN  品番
    p_revision            : IN  版数
    p_vendor              : IN  仕入先
    p_pur_loc             : IN  仕入先LOC
    p_rec_date            : IN  適用日付
*******************************************************************************/
FUNCTION fn_get_unitprice(
  p_ccn                 IN VARCHAR2
  ,p_item               IN VARCHAR2
  ,p_revision           IN VARCHAR2
  ,p_vendor             IN VARCHAR2
  ,p_pur_loc            IN VARCHAR2
  ,p_rec_date           IN DATE
) RETURN NUMBER
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

  c_peve_unit_price     NUMBER;
BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_insert_c_c303d';

  SELECT unit_price
  INTO c_peve_unit_price
  FROM (
    SELECT
       ccn
      ,item
      ,revision
      ,vendor
      ,pur_loc
      ,unit_price
      ,ROW_NUMBER() OVER
        (
        ORDER BY a_ivenpq.iven_pd_date ASC
        ) iven_pq_row_number
    FROM iven_pq a_ivenpq
      WHERE  a_ivenpq.ccn       = p_ccn
      AND a_ivenpq.item         = p_item
      AND a_ivenpq.revision     = p_revision
      AND a_ivenpq.vendor       = p_vendor
      AND a_ivenpq.pur_loc      = p_pur_loc
      AND a_ivenpq.iven_pd_date >= p_rec_date
      AND a_ivenpq.iven_pq_qty  = 0
      )
  WHERE iven_pq_row_number = 1;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_peve_unit_price;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 0;

END fn_get_unitprice;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [支給材料報告ワーク]データ出力
  概要   : 支給材料報告として集計されたデータを[支給材料報告]に書き込み
  名前   : pr_insert_c_c303d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c303d                 : IN  顧客支給材料報告ワーク
*******************************************************************************/
PROCEDURE pr_insert_c_c303d(
  p_c303d   IN   c_c303d%ROWTYPE
)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_insert_c_c303d';

  INSERT INTO c_c303d
       (process_id
       ,ccn
       ,provision_date
       ,provision_no
       ,ccn_name
       ,gtc
       ,item
       ,revision
       ,item_description
       ,vendor
       ,pur_loc
       ,vendor_name
       ,cussup_payee
       ,cussup_payee_name
       ,buy_unit_price
       ,buy_qty1
       ,buy_qty2
       ,buy_qty3
       ,buy_qty4
       ,buy_qty5
       ,buy_qty6
       ,buy_qty7
       ,buy_qty8
       ,buy_qty9
       ,buy_qty10
       ,buy_qty11
       ,buy_qty12
       ,buy_qty13
       ,buy_qty14
       ,buy_qty15
       ,buy_qty16
       ,buy_qty17
       ,buy_qty18
       ,buy_qty19
       ,buy_qty20
       ,buy_qty21
       ,buy_qty22
       ,buy_qty23
       ,buy_qty24
       ,buy_qty25
       ,buy_qty26
       ,buy_qty27
       ,buy_qty28
       ,buy_qty29
       ,buy_qty30
       ,buy_qty31
       ,buy_qty_total
       ,buy_amt_total
  )VALUES (
        p_c303d.process_id
       ,p_c303d.ccn
       ,p_c303d.provision_date
       ,p_c303d.provision_no
       ,NVL(p_c303d.ccn_name,' ')
       ,NVL(p_c303d.gtc,' ')
       ,p_c303d.item
       ,p_c303d.revision
       ,p_c303d.item_description
       ,p_c303d.vendor
       ,p_c303d.pur_loc
       ,NVL(p_c303d.vendor_name,' ')
       ,NVL(p_c303d.cussup_payee,' ')
       ,NVL(p_c303d.cussup_payee_name,' ')
       ,p_c303d.buy_unit_price
       ,p_c303d.buy_qty1
       ,p_c303d.buy_qty2
       ,p_c303d.buy_qty3
       ,p_c303d.buy_qty4
       ,p_c303d.buy_qty5
       ,p_c303d.buy_qty6
       ,p_c303d.buy_qty7
       ,p_c303d.buy_qty8
       ,p_c303d.buy_qty9
       ,p_c303d.buy_qty10
       ,p_c303d.buy_qty11
       ,p_c303d.buy_qty12
       ,p_c303d.buy_qty13
       ,p_c303d.buy_qty14
       ,p_c303d.buy_qty15
       ,p_c303d.buy_qty16
       ,p_c303d.buy_qty17
       ,p_c303d.buy_qty18
       ,p_c303d.buy_qty19
       ,p_c303d.buy_qty20
       ,p_c303d.buy_qty21
       ,p_c303d.buy_qty22
       ,p_c303d.buy_qty23
       ,p_c303d.buy_qty24
       ,p_c303d.buy_qty25
       ,p_c303d.buy_qty26
       ,p_c303d.buy_qty27
       ,p_c303d.buy_qty28
       ,p_c303d.buy_qty29
       ,p_c303d.buy_qty30
       ,p_c303d.buy_qty31
       ,p_c303d.buy_qty_total
       ,p_c303d.buy_amt_total
       );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_insert_c_c303d;

END C_C5201Q;
/

