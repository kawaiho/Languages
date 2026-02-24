CREATE OR REPLACE PACKAGE GLOVIA.C_D0201Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : [共通部品]計画数日割部品
  概要   : SOカレンダまたはPEVEカレンダを参照して計画数を日割設定する
  名前   : C_D0201Q
  履歴   :
    2014-03-07  FW)ASANO  新規作成  V1.000
*******************************************************************************/

  -- 計画数日割処理
  PROCEDURE pr_d0201q_main(
      p_process_id      IN  VARCHAR2
    , p_user_id         IN  VARCHAR2
    , p_program_id      IN  VARCHAR2
    , p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , business_div      IN  VARCHAR2
    , private_date      IN  VARCHAR2
    , month_qty         IN  NUMBER
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
    , day_qty1          OUT VARCHAR2
    , day_qty2          OUT VARCHAR2
    , day_qty3          OUT VARCHAR2
    , day_qty4          OUT VARCHAR2
    , day_qty5          OUT VARCHAR2
    , day_qty6          OUT VARCHAR2
    , day_qty7          OUT VARCHAR2
    , day_qty8          OUT VARCHAR2
    , day_qty9          OUT VARCHAR2
    , day_qty10         OUT VARCHAR2
    , day_qty11         OUT VARCHAR2
    , day_qty12         OUT VARCHAR2
    , day_qty13         OUT VARCHAR2
    , day_qty14         OUT VARCHAR2
    , day_qty15         OUT VARCHAR2
    , day_qty16         OUT VARCHAR2
    , day_qty17         OUT VARCHAR2
    , day_qty18         OUT VARCHAR2
    , day_qty19         OUT VARCHAR2
    , day_qty20         OUT VARCHAR2
    , day_qty21         OUT VARCHAR2
    , day_qty22         OUT VARCHAR2
    , day_qty23         OUT VARCHAR2
    , day_qty24         OUT VARCHAR2
    , day_qty25         OUT VARCHAR2
    , day_qty26         OUT VARCHAR2
    , day_qty27         OUT VARCHAR2
    , day_qty28         OUT VARCHAR2
    , day_qty29         OUT VARCHAR2
    , day_qty30         OUT VARCHAR2
    , day_qty31         OUT VARCHAR2
    , sum_qty           OUT NUMBER
  );

END C_D0201Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_D0201Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  -- パッケージID
  c_program_name            CONSTANT VARCHAR2(8) := 'C_D0201Q';

  -- メッセージ
  -- 客先品番／車種紐付マスタ未登録
  c_messageid_W0930         CONSTANT VARCHAR2(5) := 'W0930';

  -- 顧客納入場所マスタ未登録
  c_messageid_W0575         CONSTANT VARCHAR2(5) := 'W0575';

  -- 内示年月チェック
  c_messageid_W0931         CONSTANT VARCHAR2(5) := 'W0931';

  -- SOカレンダおよびPEVEカレンダ未登録
  c_messageid_W0785         CONSTANT VARCHAR2(5) := 'W0785';

  -- SOカレンダおよびPEVEカレンダに稼働日が存在しない
  c_messageid_W0786         CONSTANT VARCHAR2(5) := 'W0786';

  -- 合計計画数が入力引数の月度計画数を超えた場合
  c_messageid_W0787         CONSTANT VARCHAR2(5) := 'W0787';

  -- 汎用マスタ取得
  c_messageid_E0225         CONSTANT VARCHAR2(5) := 'E0225';

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_warning        CONSTANT NUMBER(3)   := 1;        -- ワーニング終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 2;        -- 異常終了

  c_p_ret_code_nothing      CONSTANT NUMBER(3)   := 1;        -- データなし


  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- [PEVEカレンダ]、[SOカレンダ] を検索するカーソル
  CURSOR cur_sc_qty_sum(
      p_ccn           VARCHAR2      -- 引数.会社コード
    , g_moji1         VARCHAR2      -- [汎用マスタ]文字１
    , g_moji2         VARCHAR2      -- [汎用マスタ]文字２
    , private_date    VARCHAR2      -- 引数.内示年月
    , g_socal_id      VARCHAR2      -- [顧客納入場所マスタ]カレンダID
  )
  IS
    SELECT
        BB.ccn AS so_ccn                         -- [SOカレンダ]会社コード
      , BB.socal_id AS so_socal_id               -- [SOカレンダ]カレンダID
      , AA.cal_date_is_holiday AS holiday_flag   -- [PEVEカレンダ]休日フラグ
      , SUBSTR(BB.user_alpha1,1,1) AS ope_type   -- [SOカレンダ]稼働区分(ユーザ英字１)
    FROM
      cal_wrkd AA LEFT OUTER JOIN
      (SELECT
        CC.ccn AS ccn                               -- [SOカレンダ]会社コード
      , CC.socalwd_date AS socalwd_date             -- [SOカレンダ]カレンダ日付
      , CC.socal_id AS socal_id                     -- [SOカレンダ]カレンダID
      , SUBSTR(CC.user_alpha1,1,1) AS user_alpha1   -- [SOカレンダ]稼働区分(ユーザ英字１)
       FROM socalwd CC
       WHERE CC.ccn = p_ccn
         AND TO_CHAR(CC.socalwd_date, 'YYYYMM') = private_date
         AND CC.socal_id = g_socal_id) BB
    ON
          AA.ccn = BB.ccn
      AND AA.cal_date = BB.socalwd_date
    WHERE
          AA.ccn = p_ccn
      AND AA.wrkd_wc = g_moji1
      AND AA.wrkd_type = g_moji2
      AND TO_CHAR(AA.cal_date, 'YYYYMM') = private_date
    ORDER BY AA.ccn, AA.cal_date
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_socal_id             VARCHAR2(8) := '';   -- カレンダID
  g_ope_cnt              NUMBER(5) := 0;      -- 稼働日数
  g_last_date            VARCHAR2(2) := '';   -- カレンダ末日または最終納入日(DD)

  g_d104d                c_d104d%ROWTYPE := NULL;   -- 客先品番／車種紐付マスタ
  g_d103d                c_d103d%ROWTYPE := NULL;   -- 顧客納入場所マスタ
  g_cal_wrkd             cal_wrkd%ROWTYPE := NULL;  -- SOカレンダ
  g_x107d                c_x107d%ROWTYPE := NULL;   -- 汎用マスタ(BASE_WORKCENTER)
  g_moji1                VARCHAR2(20) := '';        -- 汎用マスタ(文字１)
  g_moji2                VARCHAR2(10) := '';        -- 汎用マスタ(文字２)

  -- 稼働区分を設定する配列(月の最大日数分)
  TYPE g_qty_array IS VARRAY(31) OF VARCHAR2(2) NOT NULL;
  g_qty_ary g_qty_array := g_qty_array();

  -- 収容数の計算結果を設定する配列(月の最大日数分)
  -- 1つ目は呼び出し元へ返す領域、2つ目は計算用の一時領域
  TYPE day_qty_array IS VARRAY(31) OF NUMBER(11) NOT NULL;
  day_qty day_qty_array := day_qty_array();
  day_qty_wk day_qty_array := day_qty_array();

  -- 実行中プロシージャ名
  g_active_proc          VARCHAR2(30) := '';      -- 実行中プロシージャ名

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  PROCEDURE pr_main(
      p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , business_div      IN  VARCHAR2
    , private_date      IN  VARCHAR2
    , month_qty         IN  NUMBER
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
    , day_qty1          OUT VARCHAR2
    , day_qty2          OUT VARCHAR2
    , day_qty3          OUT VARCHAR2
    , day_qty4          OUT VARCHAR2
    , day_qty5          OUT VARCHAR2
    , day_qty6          OUT VARCHAR2
    , day_qty7          OUT VARCHAR2
    , day_qty8          OUT VARCHAR2
    , day_qty9          OUT VARCHAR2
    , day_qty10         OUT VARCHAR2
    , day_qty11         OUT VARCHAR2
    , day_qty12         OUT VARCHAR2
    , day_qty13         OUT VARCHAR2
    , day_qty14         OUT VARCHAR2
    , day_qty15         OUT VARCHAR2
    , day_qty16         OUT VARCHAR2
    , day_qty17         OUT VARCHAR2
    , day_qty18         OUT VARCHAR2
    , day_qty19         OUT VARCHAR2
    , day_qty20         OUT VARCHAR2
    , day_qty21         OUT VARCHAR2
    , day_qty22         OUT VARCHAR2
    , day_qty23         OUT VARCHAR2
    , day_qty24         OUT VARCHAR2
    , day_qty25         OUT VARCHAR2
    , day_qty26         OUT VARCHAR2
    , day_qty27         OUT VARCHAR2
    , day_qty28         OUT VARCHAR2
    , day_qty29         OUT VARCHAR2
    , day_qty30         OUT VARCHAR2
    , day_qty31         OUT VARCHAR2
    , sum_qty           OUT NUMBER
    );

  -- [客先品番／車種紐付マスタ]を検索する
  PROCEDURE pr_d104d_check(
      p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , private_date      IN  VARCHAR2
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
    );

  -- [顧客納入場所マスタ]を検索する
  PROCEDURE pr_d103d_check(
      p_ccn           IN  VARCHAR2
    , p_customer      IN  VARCHAR2
    , p_cus_ship_loc  IN  VARCHAR2
    , p_cs_customer   IN  VARCHAR2
    , p_cs_factory    IN  VARCHAR2
    , p_cs_delv_loc   IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    );

  -- [PEVEカレンダ]の存在チェックを行う
  PROCEDURE pr_calender_check(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    );

  -- [PEVEカレンダ]および[SOカレンダ]に稼働日設定があるかチェックを行う
  PROCEDURE pr_calender_ope_check(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    );

  -- [SOカレンダ]および[PEVEカレンダ]を検索し、稼働区分と休日フラグを取得する
  PROCEDURE pr_ope_get(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    );

  -- 計画数の日割設定を行う
  PROCEDURE pr_prd_qty_set(
      business_div    IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , month_qty       IN  NUMBER
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    , day_qty         OUT day_qty_array
    , sum_qty         OUT NUMBER
    );

  -- [汎用マスタ]を検索してフレックス勤務帯のキー値を取得
  PROCEDURE pr_get_x107d(
      p_ccn           IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  );

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計画数日割処理
  概要   : 主処理の呼出しを行う
  名前   : pr_d0201q_main
  戻り値 : 処理結果コード
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id     : IN  ProIV識別子
    p_user_id        : IN  ユーザマスタのログオンID
    p_program_id     : IN  VB画面ID
    p_ccn            : IN  会社コード
    p_customer       : IN  顧客コード
    p_cus_buy_loc    : IN  顧客購買ロケーション
    p_cus_ship_loc   : IN  顧客出荷先ロケーション
    p_cus_item       : IN  顧客品目番号
    p_cus_rev        : IN  顧客品目版数
    p_cs_customer    : IN  出荷先顧客コード
    p_cs_factory     : IN  出荷先工区コード
    p_cs_delv_loc    : IN  納入場所コード
    p_effbeg_date    : IN  有効開始日
    business_div     : IN  業務区分
    private_date     : IN  内示年月
    month_qty        : IN  月度計画数
    p_ret_code       : OUT 処理結果
    r_status         : OUT ステータス
    msg_id           : OUT メッセージID
    day_qty1         : OUT 日別計画数01
    day_qty2         : OUT 日別計画数02
    day_qty3         : OUT 日別計画数03
    day_qty4         : OUT 日別計画数04
    day_qty5         : OUT 日別計画数05
    day_qty6         : OUT 日別計画数06
    day_qty7         : OUT 日別計画数07
    day_qty8         : OUT 日別計画数08
    day_qty9         : OUT 日別計画数09
    day_qty10        : OUT 日別計画数10
    day_qty11        : OUT 日別計画数11
    day_qty12        : OUT 日別計画数12
    day_qty13        : OUT 日別計画数13
    day_qty14        : OUT 日別計画数14
    day_qty15        : OUT 日別計画数15
    day_qty16        : OUT 日別計画数16
    day_qty17        : OUT 日別計画数17
    day_qty18        : OUT 日別計画数18
    day_qty19        : OUT 日別計画数19
    day_qty20        : OUT 日別計画数20
    day_qty21        : OUT 日別計画数21
    day_qty22        : OUT 日別計画数22
    day_qty23        : OUT 日別計画数23
    day_qty24        : OUT 日別計画数24
    day_qty25        : OUT 日別計画数25
    day_qty26        : OUT 日別計画数26
    day_qty27        : OUT 日別計画数27
    day_qty28        : OUT 日別計画数28
    day_qty29        : OUT 日別計画数29
    day_qty30        : OUT 日別計画数30
    day_qty31        : OUT 日別計画数31
    sum_qty          : OUT 合計計画数
*******************************************************************************/
PROCEDURE pr_d0201q_main(
      p_process_id      IN  VARCHAR2
    , p_user_id         IN  VARCHAR2
    , p_program_id      IN  VARCHAR2
    , p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , business_div      IN  VARCHAR2
    , private_date      IN  VARCHAR2
    , month_qty         IN  NUMBER
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
    , day_qty1          OUT VARCHAR2
    , day_qty2          OUT VARCHAR2
    , day_qty3          OUT VARCHAR2
    , day_qty4          OUT VARCHAR2
    , day_qty5          OUT VARCHAR2
    , day_qty6          OUT VARCHAR2
    , day_qty7          OUT VARCHAR2
    , day_qty8          OUT VARCHAR2
    , day_qty9          OUT VARCHAR2
    , day_qty10         OUT VARCHAR2
    , day_qty11         OUT VARCHAR2
    , day_qty12         OUT VARCHAR2
    , day_qty13         OUT VARCHAR2
    , day_qty14         OUT VARCHAR2
    , day_qty15         OUT VARCHAR2
    , day_qty16         OUT VARCHAR2
    , day_qty17         OUT VARCHAR2
    , day_qty18         OUT VARCHAR2
    , day_qty19         OUT VARCHAR2
    , day_qty20         OUT VARCHAR2
    , day_qty21         OUT VARCHAR2
    , day_qty22         OUT VARCHAR2
    , day_qty23         OUT VARCHAR2
    , day_qty24         OUT VARCHAR2
    , day_qty25         OUT VARCHAR2
    , day_qty26         OUT VARCHAR2
    , day_qty27         OUT VARCHAR2
    , day_qty28         OUT VARCHAR2
    , day_qty29         OUT VARCHAR2
    , day_qty30         OUT VARCHAR2
    , day_qty31         OUT VARCHAR2
    , sum_qty           OUT NUMBER
  )
IS
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_d0201q_main';

  -- 主処理
  pr_main(
      p_ccn
    , p_customer
    , p_cus_buy_loc
    , p_cus_ship_loc
    , p_cus_item
    , p_cus_rev
    , p_cs_customer
    , p_cs_factory
    , p_cs_delv_loc
    , p_effbeg_date
    , business_div
    , private_date
    , month_qty
    , p_ret_code
    , r_status
    , msg_id
    , day_qty1
    , day_qty2
    , day_qty3
    , day_qty4
    , day_qty5
    , day_qty6
    , day_qty7
    , day_qty8
    , day_qty9
    , day_qty10
    , day_qty11
    , day_qty12
    , day_qty13
    , day_qty14
    , day_qty15
    , day_qty16
    , day_qty17
    , day_qty18
    , day_qty19
    , day_qty20
    , day_qty21
    , day_qty22
    , day_qty23
    , day_qty24
    , day_qty25
    , day_qty26
    , day_qty27
    , day_qty28
    , day_qty29
    , day_qty30
    , day_qty31
    , sum_qty
  );

  -- 配列の削除
  g_qty_ary.DELETE;
  day_qty.DELETE;
  day_qty_wk.DELETE;

  IF r_status = 0 OR r_status = 1 THEN
    -- 正常終了 OR ワーニング終了
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了
    -- ロールバック
    ROLLBACK;
  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- ロールバック
    ROLLBACK;

    RETURN;

END pr_d0201q_main;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : カレンダを取得して計画数を設定する
  名前   : pr_main
  戻り値 : 処理結果コード
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_customer       : IN  顧客コード
    p_cus_buy_loc    : IN  顧客購買ロケーション
    p_cus_ship_loc   : IN  顧客出荷先ロケーション
    p_cus_item       : IN  顧客品目番号
    p_cus_rev        : IN  顧客品目版数
    p_cs_customer    : IN  出荷先顧客コード
    p_cs_factory     : IN  出荷先工区コード
    p_cs_delv_loc    : IN  納入場所コード
    p_effbeg_date    : IN  有効開始日
    business_div     : IN  業務区分
    private_date     : IN  内示年月
    month_qty        : IN  月度計画数
    p_ret_code       : OUT 処理結果
    r_status         : OUT ステータス
    msg_id           : OUT メッセージID
    day_qty1         : OUT 日別計画数01
    day_qty2         : OUT 日別計画数02
    day_qty3         : OUT 日別計画数03
    day_qty4         : OUT 日別計画数04
    day_qty5         : OUT 日別計画数05
    day_qty6         : OUT 日別計画数06
    day_qty7         : OUT 日別計画数07
    day_qty8         : OUT 日別計画数08
    day_qty9         : OUT 日別計画数09
    day_qty10        : OUT 日別計画数10
    day_qty11        : OUT 日別計画数11
    day_qty12        : OUT 日別計画数12
    day_qty13        : OUT 日別計画数13
    day_qty14        : OUT 日別計画数14
    day_qty15        : OUT 日別計画数15
    day_qty16        : OUT 日別計画数16
    day_qty17        : OUT 日別計画数17
    day_qty18        : OUT 日別計画数18
    day_qty19        : OUT 日別計画数19
    day_qty20        : OUT 日別計画数20
    day_qty21        : OUT 日別計画数21
    day_qty22        : OUT 日別計画数22
    day_qty23        : OUT 日別計画数23
    day_qty24        : OUT 日別計画数24
    day_qty25        : OUT 日別計画数25
    day_qty26        : OUT 日別計画数26
    day_qty27        : OUT 日別計画数27
    day_qty28        : OUT 日別計画数28
    day_qty29        : OUT 日別計画数29
    day_qty30        : OUT 日別計画数30
    day_qty31        : OUT 日別計画数31
    sum_qty          : OUT 合計計画数
*******************************************************************************/
PROCEDURE pr_main(
      p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , business_div      IN  VARCHAR2
    , private_date      IN  VARCHAR2
    , month_qty         IN  NUMBER
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
    , day_qty1          OUT VARCHAR2
    , day_qty2          OUT VARCHAR2
    , day_qty3          OUT VARCHAR2
    , day_qty4          OUT VARCHAR2
    , day_qty5          OUT VARCHAR2
    , day_qty6          OUT VARCHAR2
    , day_qty7          OUT VARCHAR2
    , day_qty8          OUT VARCHAR2
    , day_qty9          OUT VARCHAR2
    , day_qty10         OUT VARCHAR2
    , day_qty11         OUT VARCHAR2
    , day_qty12         OUT VARCHAR2
    , day_qty13         OUT VARCHAR2
    , day_qty14         OUT VARCHAR2
    , day_qty15         OUT VARCHAR2
    , day_qty16         OUT VARCHAR2
    , day_qty17         OUT VARCHAR2
    , day_qty18         OUT VARCHAR2
    , day_qty19         OUT VARCHAR2
    , day_qty20         OUT VARCHAR2
    , day_qty21         OUT VARCHAR2
    , day_qty22         OUT VARCHAR2
    , day_qty23         OUT VARCHAR2
    , day_qty24         OUT VARCHAR2
    , day_qty25         OUT VARCHAR2
    , day_qty26         OUT VARCHAR2
    , day_qty27         OUT VARCHAR2
    , day_qty28         OUT VARCHAR2
    , day_qty29         OUT VARCHAR2
    , day_qty30         OUT VARCHAR2
    , day_qty31         OUT VARCHAR2
    , sum_qty           OUT NUMBER
  )
IS

    day_qty             day_qty_array;      -- 日別計画数01-031

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_main';

  -- 月度計画数がゼロの時は処理を行わない
  IF month_qty = 0 THEN
      p_ret_code := c_ret_code_ok;
      r_status := c_ret_code_ok;
      msg_id := '';

      day_qty1 := 0;
      day_qty2 := 0;
      day_qty3 := 0;
      day_qty4 := 0;
      day_qty5 := 0;
      day_qty6 := 0;
      day_qty7 := 0;
      day_qty8 := 0;
      day_qty9 := 0;
      day_qty10 := 0;
      day_qty11 := 0;
      day_qty12 := 0;
      day_qty13 := 0;
      day_qty14 := 0;
      day_qty15 := 0;
      day_qty16 := 0;
      day_qty17 := 0;
      day_qty18 := 0;
      day_qty19 := 0;
      day_qty20 := 0;
      day_qty21 := 0;
      day_qty22 := 0;
      day_qty23 := 0;
      day_qty24 := 0;
      day_qty25 := 0;
      day_qty26 := 0;
      day_qty27 := 0;
      day_qty28 := 0;
      day_qty29 := 0;
      day_qty30 := 0;
      day_qty31 := 0;
      sum_qty := 0;

      RETURN;
  END IF;

  -- [汎用マスタ]を検索してフレックス勤務帯のキー値を取得
  pr_get_x107d(
      p_ccn
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- [客先品番／車種紐付マスタ]を検索する
  pr_d104d_check(
      p_ccn
    , p_customer
    , p_cus_buy_loc
    , p_cus_ship_loc
    , p_cus_item
    , p_cus_rev
    , p_cs_customer
    , p_cs_factory
    , p_cs_delv_loc
    , p_effbeg_date
    , private_date
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- [顧客納入場所マスタ]を検索する
  pr_d103d_check(
      p_ccn
    , p_customer
    , p_cus_ship_loc
    , p_cs_customer
    , p_cs_factory
    , p_cs_delv_loc
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- [PEVEカレンダ]の存在チェックを行う
  pr_calender_check(
      p_ccn
    , private_date
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- [PEVEカレンダ]および[SOカレンダ]に稼働日設定があるかチェックを行う
  pr_calender_ope_check(
      p_ccn
    , private_date
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- [SOカレンダ]および[PEVEカレンダ]を検索し、稼働区分と休日フラグを取得する
  pr_ope_get(
      p_ccn
    , private_date
    , p_ret_code
    , r_status
    , msg_id
  );

  IF r_status != 0 THEN
      RETURN;
  END IF;

  -- 計画数の日割設定を行う
  pr_prd_qty_set(
      business_div
    , private_date
    , month_qty
    , p_ret_code
    , r_status
    , msg_id
    , day_qty
    , sum_qty
  );

  IF r_status = 2 THEN
      RETURN;
  END IF;

  -- 配列に設定した日別計画数を引数の日別計画数01から031に分けて格納する
  day_qty1 := day_qty(1);
  day_qty2 := day_qty(2);
  day_qty3 := day_qty(3);
  day_qty4 := day_qty(4);
  day_qty5 := day_qty(5);
  day_qty6 := day_qty(6);
  day_qty7 := day_qty(7);
  day_qty8 := day_qty(8);
  day_qty9 := day_qty(9);
  day_qty10 := day_qty(10);
  day_qty11 := day_qty(11);
  day_qty12 := day_qty(12);
  day_qty13 := day_qty(13);
  day_qty14 := day_qty(14);
  day_qty15 := day_qty(15);
  day_qty16 := day_qty(16);
  day_qty17 := day_qty(17);
  day_qty18 := day_qty(18);
  day_qty19 := day_qty(19);
  day_qty20 := day_qty(20);
  day_qty21 := day_qty(21);
  day_qty22 := day_qty(22);
  day_qty23 := day_qty(23);
  day_qty24 := day_qty(24);
  day_qty25 := day_qty(25);
  day_qty26 := day_qty(26);
  day_qty27 := day_qty(27);
  day_qty28 := day_qty(28);
  day_qty29 := day_qty(29);
  day_qty30 := day_qty(30);
  day_qty31 := day_qty(31);

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_ret_code_error;
    r_status := c_ret_code_error;
    RAISE;

END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 客先品番／車種紐付マスタ存在チェック処理
  概要   : [客先品番／車種紐付マスタ]を検索する
  名前   : pr_d104d_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn            : IN  会社コード
    p_customer       : IN  顧客コード
    p_cus_buy_loc    : IN  顧客購買ロケーション
    p_cus_ship_loc   : IN  顧客出荷先ロケーション
    p_cus_item       : IN  顧客品目番号
    p_cus_rev        : IN  顧客品目版数
    p_cs_customer    : IN  出荷先顧客コード
    p_cs_factory     : IN  出荷先工区コード
    p_cs_delv_loc    : IN  納入場所コード
    p_effbeg_date    : IN  有効開始日
    private_date     : IN  内示年月
    p_ret_code       : OUT 処理結果
    r_status         : OUT ステータス
    msg_id           : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_d104d_check(
      p_ccn             IN  VARCHAR2
    , p_customer        IN  VARCHAR2
    , p_cus_buy_loc     IN  VARCHAR2
    , p_cus_ship_loc    IN  VARCHAR2
    , p_cus_item        IN  VARCHAR2
    , p_cus_rev         IN  VARCHAR2
    , p_cs_customer     IN  VARCHAR2
    , p_cs_factory      IN  VARCHAR2
    , p_cs_delv_loc     IN  VARCHAR2
    , p_effbeg_date     IN  DATE
    , private_date      IN  VARCHAR2
    , p_ret_code        OUT NUMBER
    , r_status          OUT VARCHAR2
    , msg_id            OUT VARCHAR2
  )
IS
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_d104d_check';

  g_d104d := NULL;

  -- [客先品番／車種紐付マスタ]を検索する
  SELECT * INTO g_d104d
    FROM c_d104d
  WHERE
        ccn            = p_ccn
    AND customer       = p_customer
    AND cus_buy_loc    = p_cus_buy_loc
    AND cus_ship_loc   = p_cus_ship_loc
    AND cus_item       = p_cus_item
    AND cus_rev        = p_cus_rev
    AND cs_customer    = p_cs_customer
    AND cs_factory     = p_cs_factory
    AND cs_delv_loc    = p_cs_delv_loc
    AND effbeg_date    = p_effbeg_date
    AND temp_entry_flg = ' '
  ;

  -- 内示年月チェック
  IF TO_CHAR(g_d104d.final_delivery_date, 'YYYYMM') < private_date THEN

      p_ret_code := c_p_ret_code_nothing;
      r_status := c_ret_code_error;
      msg_id := c_messageid_W0931;
  ELSE

      p_ret_code := c_ret_code_ok;
      r_status := c_ret_code_ok;
      msg_id := '';
  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0930;
    RETURN;

END pr_d104d_check;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 顧客納入場所マスタ存在チェック処理
  概要   : [顧客納入場所マスタ]を検索する
  名前   : pr_d103d_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_customer     : IN  顧客コード
    p_cus_ship_loc : IN  顧客出荷先ロケーション
    p_cs_customer  : IN  出荷先顧客コード
    p_cs_factory   : IN  出荷先工区コード
    p_cs_delv_loc  : IN  納入場所コード
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_d103d_check(
      p_ccn           IN  VARCHAR2
    , p_customer      IN  VARCHAR2
    , p_cus_ship_loc  IN  VARCHAR2
    , p_cs_customer   IN  VARCHAR2
    , p_cs_factory    IN  VARCHAR2
    , p_cs_delv_loc   IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  )
IS
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_d103d_check';

  -- 変数を初期化
  g_d103d := NULL;
  g_socal_id := '';

  -- [顧客納入場所マスタ]を検索する
  SELECT * INTO g_d103d
    FROM c_d103d
  WHERE
        ccn          = p_ccn
    AND customer     = p_customer
    AND cus_ship_loc = p_cus_ship_loc
    AND cs_customer  = p_cs_customer
    AND cs_factory   = p_cs_factory
    AND cs_delv_loc  = p_cs_delv_loc
  ;

  -- カレンダIDをグローバル変数に設定
  g_socal_id := g_d103d.socal_id;

  p_ret_code := c_ret_code_ok;
  r_status := c_ret_code_ok;
  msg_id := '';
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0575;
    RETURN;

END pr_d103d_check;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : カレンダ存在チェック処理
  概要   : [PEVEカレンダ]の存在チェックを行う
  名前   : pr_calender_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    private_date   : IN  内示年月
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_calender_check(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  )
IS
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_calender_check';

  g_cal_wrkd := NULL;

  -- [PEVEカレンダ]の存在チェック
  SELECT * INTO g_cal_wrkd
  FROM
    cal_wrkd
  WHERE
        ccn = p_ccn
    AND wrkd_wc = g_moji1
    AND wrkd_type = g_moji2
    AND TO_CHAR(cal_date, 'YYYYMM') = private_date
    AND ROWNUM = 1
  ;

  p_ret_code := c_ret_code_ok;
  r_status := c_ret_code_ok;
  msg_id := '';
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0785;
    RETURN;

END pr_calender_check;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 稼働日存在チェック処理
  概要   : [PEVEカレンダ]および[SOカレンダ]に稼働日設定があるかチェックを行う
  名前   : pr_calender_ope_check
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    private_date   : IN  内示年月
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_calender_ope_check(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  )
IS
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_calender_ope_check';

  -- [PEVEカレンダ]および[SOカレンダ]の稼働日存在チェック
  SELECT AA.* INTO g_cal_wrkd
  FROM
    cal_wrkd AA LEFT OUTER JOIN socalwd BB
  ON
        AA.ccn = BB.ccn
    AND AA.cal_date = BB.socalwd_date
  WHERE
        AA.ccn = p_ccn
    AND AA.wrkd_wc = g_moji1
    AND AA.wrkd_type = g_moji2
    AND TO_CHAR(AA.cal_date, 'YYYYMM') = private_date
    AND (AA.cal_date_is_holiday = ' '
         OR
        (BB.ccn IS NOT NULL AND
         BB.socal_id = g_socal_id AND
         SUBSTR(BB.user_alpha1,1,1) != '0')
        )
    AND ROWNUM = 1
  ;

  p_ret_code := c_ret_code_ok;
  r_status := c_ret_code_ok;
  msg_id := '';
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0786;
    RETURN;

END pr_calender_ope_check;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 稼働日取得処理
  概要   : [SOカレンダ]および[PEVEカレンダ]を検索し、稼働区分と休日フラグを取得する
  名前   : pr_ope_get
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    private_date   : IN  内示年月
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_ope_get(
      p_ccn           IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  )
IS
  v_day_cnt           NUMBER(5) := 0;         -- 日付のカウント用(0で開始)
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_ope_get';

  -- 配列領域を初期化
  g_qty_ary.EXTEND(31);

  -- 変数を初期化
  v_day_cnt := 0;
  g_ope_cnt := 0;
  g_last_date := '';

  -- [SOカレンダ]および[PEVEカレンダ]を検索し、稼働区分と休日フラグを取得して
  -- 稼働区分を配列に設定する
  -- [SOカレンダ]稼働区分 = '2'(全稼働) → '2'
  -- [SOカレンダ]稼働区分 = '1'(半稼働) → '1'
  -- [SOカレンダ]稼働区分 = '0'(非稼働) → '0'
  -- [PEVEカレンダ]休日フラグ = ' '(稼働) → '2'
  -- [PEVEカレンダ]休日フラグ = 'Y'(稼働) → '0'

  -- 末日の設定
  IF TO_CHAR(g_d104d.final_delivery_date, 'YYYYMM') = private_date THEN

    -- 最終納入日の日を設定
    g_last_date  :=  TO_CHAR(g_d104d.final_delivery_date, 'DD');

  ELSE

    -- 内示年月の末日を設定
    g_last_date  :=  TO_CHAR(LAST_DAY(TO_DATE(private_date || '01','YYYYMMDD')), 'DD');

  END IF;

  FOR rec IN cur_sc_qty_sum(
      p_ccn           -- 引数.会社コード
    , g_moji1         -- [汎用マスタ]文字１
    , g_moji2         -- [汎用マスタ]文字２
    , private_date    -- 引数.内示年月
    , g_socal_id      -- [顧客納入場所マスタ]カレンダID
  )
  LOOP

    IF g_last_date > v_day_cnt THEN   -- 1日から「末日または最終納入日」まで繰り返す

      v_day_cnt := v_day_cnt + 1;              -- 日付を1日加算

      IF rec.so_ccn IS NOT NULL AND
         rec.so_socal_id = g_socal_id THEN     -- カレンダIDの一致する[SOカレンダ]が存在する場合

        IF rec.ope_type = '2' THEN     -- [SOカレンダ]稼働区分が全稼働の場合

          g_qty_ary(v_day_cnt) := '2';
          g_ope_cnt := g_ope_cnt + 1;    -- 稼働日数を加算

        ELSIF rec.ope_type = '1' THEN    -- [SOカレンダ]稼働区分が半稼働の場合

          g_qty_ary(v_day_cnt) := '1';
          g_ope_cnt := g_ope_cnt + 1;    -- 稼働日数を加算

        ELSIF rec.ope_type = '0' THEN    -- [SOカレンダ]稼働区分が非稼働の場合

          g_qty_ary(v_day_cnt) := '0';

        END IF;

      ELSE                               -- [SOカレンダ]が存在しない場合

        -- [PEVEカレンダ]休日フラグが稼働日の場合
        IF rec.holiday_flag = ' ' OR rec.holiday_flag IS NULL THEN

          g_qty_ary(v_day_cnt) := '2';
          g_ope_cnt := g_ope_cnt + 1;    -- 稼働日数を加算

        -- [PEVEカレンダ]休日フラグが休日の場合
        ELSIF rec.holiday_flag = 'Y' THEN

          g_qty_ary(v_day_cnt) := '0';

        END IF;

      END IF;

    ELSE

      EXIT;                              -- 末日または最終納入日に到達したらLOOPを抜ける

    END IF;

  END LOOP;

  -- 稼働日数が1日もなかった場合はエラーを返す
  IF g_ope_cnt = 0 THEN
    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0786;
    RETURN;
  END IF;

  p_ret_code := c_ret_code_ok;
  r_status := c_ret_code_ok;
  msg_id := '';
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_ret_code_error;
    r_status := c_ret_code_error;
    msg_id := 'pr_ope_get error';
    RETURN;

END pr_ope_get;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 計画数日割設定処理
  概要   : 計画数の日割設定を行う
  名前   : pr_prd_qty_set
--------------------------------------------------------------------------------
  パラメタ一覧
    business_div   : IN  業務区分
    private_date   : IN  内示年月
    month_qty      : IN  月度計画数
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
    day_qty        : OUT 日別計画数01031
    sum_qty        : OUT 合計計画数
*******************************************************************************/
PROCEDURE pr_prd_qty_set(
      business_div    IN  VARCHAR2
    , private_date    IN  VARCHAR2
    , month_qty       IN  NUMBER
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
    , day_qty         OUT day_qty_array
    , sum_qty         OUT NUMBER
  )
IS
  v_day_cnt           NUMBER(5) := 1;     -- 日付のカウント用(初回は配列用に1で開始)
  v_cyl_cnt           NUMBER(20) := 1;    -- 周回カウント用
  v_second_flg        VARCHAR2(1) := '';  -- 第二稼働日判定用
  v_sum_qty           NUMBER(20) := 0;    -- 合計計画数カウント用
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_prd_qty_set';

  -- 配列領域を初期化
  day_qty_wk.EXTEND(31);

  -- 配列を初期化
  WHILE 31 >= v_day_cnt LOOP

    day_qty_wk(v_day_cnt) := 0;
    v_day_cnt := v_day_cnt + 1;

  END LOOP;

  -- 日付を1日に戻す(0で開始)
  v_day_cnt := 0;

  -- TMC補給(引数.業務区分＝02(TMC補給) or 04(その他)且つ
  -- [客先品番／車種紐付マスタ]生産指示区分＝02(計画) or 04(JB))且つ
  -- 月度計画数が稼働日に満たない場合

  IF (business_div = '02' OR business_div = '04') AND
     (g_d104d.prod_ind_div = '02' OR g_d104d.prod_ind_div = '04') AND
     g_ope_cnt > CEIL(month_qty / g_d104d.del_qty_mult) THEN

    -- 第一稼働日に月度計画数を全量設定
    WHILE g_last_date > v_day_cnt LOOP

      v_day_cnt := v_day_cnt + 1;               -- 日付を1日加算

      IF g_qty_ary(v_day_cnt) = '2' OR
         g_qty_ary(v_day_cnt) = '1' THEN        -- 稼働区分が全稼働または半稼働の場合

        day_qty_wk(v_day_cnt) := month_qty;     -- 第一稼働日に全量を設定
        v_sum_qty := month_qty;                 -- 合計計画数に全量を設定
        EXIT;

      END IF;

    END LOOP;

  -- 単品部品(引数.業務区分＝02(TMC補給) or 03(外販) or 04(その他)且つ
  -- [客先品番／車種紐付マスタ]生産指示区分＝01(少量) or 03(単品部品))の場合
  ELSIF (business_div = '02' OR business_div = '03' OR business_div = '04') AND
     (g_d104d.prod_ind_div = '01' OR g_d104d.prod_ind_div = '03') THEN

    v_sum_qty := 0;                       -- 合計計画数を初期化

    -- 第二稼働日に月度計画数を全量設定
    WHILE g_last_date > v_day_cnt LOOP

      v_day_cnt := v_day_cnt + 1;               -- 日付を1日加算

      IF g_qty_ary(v_day_cnt) = '2' OR
         g_qty_ary(v_day_cnt) = '1' THEN        -- 稼働区分が全稼働または半稼働の場合

        IF v_second_flg = '1' THEN              -- 第一稼働日を通過している場合

          day_qty_wk(v_day_cnt) := month_qty;   -- 第二稼働日に全量を設定
          v_sum_qty := month_qty;               -- 合計計画数に全量を設定
          EXIT;

        END IF;

        v_second_flg := '1';                    -- 第一稼働日を通過したらフラグを立てる

      END IF;

    END LOOP;

  -- 上記以外の場合、計画数の日割設定を行う
  ELSE

    v_sum_qty := 0;                       -- 合計計画数を初期化

    WHILE month_qty > v_sum_qty LOOP      -- 月度計画数をすべて振り分けるまで繰り返す

      -- 末日または最終納入日まで処理を繰り返す(＝稼働区分が設定されていない部分まで繰り返す)
      -- 末日または最終納入日まで一周したら１日から再度振り分ける
      WHILE month_qty > v_sum_qty AND g_last_date > v_day_cnt LOOP

        v_day_cnt := v_day_cnt + 1;                -- 日付を1日加算

        IF g_qty_ary(v_day_cnt) = '2' THEN        -- 稼働区分が全稼働の場合

          day_qty_wk(v_day_cnt) := day_qty_wk(v_day_cnt) + g_d104d.del_qty_mult;
          v_sum_qty := v_sum_qty + g_d104d.del_qty_mult;   -- 合計計画数に納入まるめ数を加算

        ELSIF g_qty_ary(v_day_cnt) = '1' THEN     -- 稼働区分が半稼働の場合

          IF  MOD(v_cyl_cnt,2) = 1 THEN           -- 半稼働の時は周回カウントが奇数回の時のみ計画数を振り分ける

            day_qty_wk(v_day_cnt) := day_qty_wk(v_day_cnt) + g_d104d.del_qty_mult;
            v_sum_qty := v_sum_qty + g_d104d.del_qty_mult;   -- 合計計画数に納入まるめ数を加算

          END IF;

        END IF;

      END LOOP;

      v_day_cnt := 0;                              -- 日付を1日に戻す(0で開始)
      v_cyl_cnt := v_cyl_cnt + 1;                  -- 周回カウントを加算

    END LOOP;

  END IF;

  -- 稼働日数が1日もなかった場合はエラーを返す
  IF v_sum_qty = 0 THEN
    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_W0786;
    RETURN;
  END IF;

  -- 一時領域を返却用領域に格納
  day_qty := day_qty_wk;
  sum_qty := v_sum_qty;

  -- 合計計画数が月度計画数より多い時はワーニングを返却する
  --IF sum_qty > month_qty THEN

  --p_ret_code := c_ret_code_ok;
  --r_status := c_ret_code_warning;
  --msg_id := c_messageid_W0787;

  --ELSE

    p_ret_code := c_ret_code_ok;
    r_status := c_ret_code_ok;
    msg_id := '';

  --END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_ret_code_error;
    r_status := c_ret_code_error;
    msg_id := 'pr_prd_qty_set error';
    RETURN;

END pr_prd_qty_set;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : フレックス勤務帯取得処理
  概要   : [汎用マスタ]を検索してフレックス勤務帯のキー値を取得
  名前   : pr_get_x107d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_ret_code     : OUT 処理結果
    r_status       : OUT ステータス
    msg_id         : OUT メッセージID
*******************************************************************************/
PROCEDURE pr_get_x107d(
      p_ccn           IN  VARCHAR2
    , p_ret_code      OUT NUMBER
    , r_status        OUT VARCHAR2
    , msg_id          OUT VARCHAR2
  )
IS
  v_code_masloc       VARCHAR2(5) := 'ALL';               -- 汎用マスタ検索キー(マスタロケーション)
  v_code_key1         VARCHAR2(20) := 'BASE_WORKCENTER';  -- 汎用マスタ検索キー(コードキー１)
  v_code_key2         VARCHAR2(10) := 'SHIPMENT';         -- 汎用マスタ検索キー(コードキー２)
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_get_x107d';

  g_x107d := NULL;

  -- [汎用マスタ]を検索する
  SELECT * INTO g_x107d
    FROM c_x107d
   WHERE ccn        = p_ccn
     AND mas_loc    = v_code_masloc
     AND code_key1  = v_code_key1
     AND code_key2  = v_code_key2
  ;

  -- フレックス勤務帯のキー値を設定
  g_moji1 := g_x107d.characters_short1;     -- 文字１
  g_moji2 := g_x107d.characters_short2;     -- 文字２

  p_ret_code := c_ret_code_ok;
  r_status := c_ret_code_ok;
  msg_id := '';
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    p_ret_code := c_p_ret_code_nothing;
    r_status := c_ret_code_error;
    msg_id := c_messageid_E0225;
    RETURN;

END pr_get_x107d;

END C_D0201Q;
/
