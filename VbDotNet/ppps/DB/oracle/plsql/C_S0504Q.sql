CREATE OR REPLACE PACKAGE C_S0504Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICSかんばん設定枚数変更連携バッチ
  概要   : 追加/変更されたかんばん設定枚数マスタ情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : C_S0504Q
  履歴   :
    2017-10-11  FJ)S.ITOH         新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/

  -- TOPICSかんばん設定枚数変更連携バッチ(コミットあり)
  PROCEDURE pr_s0504q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

  -- TOPICSかんばん設定枚数変更連携バッチ(コミットなし)
  PROCEDURE pr_s0504q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );
  
END C_S0504Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0504Q AS

  ------------------------------------
  -- グローバル定数定義 ※各PG毎に編集
  ------------------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0504Q';             -- PG名称
  c_bat_id                    CONSTANT VARCHAR2(6)   := 'S0504B';               -- バッチID
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0504q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0504q_sub_main';   -- コミットなし
  
  ----------------------------
  -- グローバル変数定義
  ----------------------------
  /*******共通定義(変更禁止）****************************************************************************************/
  /**/ --【共通定数のコピー】
  /**/ g_msg_id         CONSTANT C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID
  /**/ g_const_char     CONSTANT C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数(30)
  /**/ g_const_num      CONSTANT C_S9902Q.tbl_const_num  := C_S9902Q.g_tbl_const_num;    -- 数値型の定数(12,4)
  /**/ g_tbl_div_no     CONSTANT C_S9903Q.tbl_div_no     := C_S9903Q.g_tbl_div_no;       -- 区分コード
  /**/ g_tbl_div_dtl_no CONSTANT C_S9903Q.tbl_div_dtl_no := C_S9903Q.g_tbl_div_dtl_no;   -- 区分明細コード
  /**/ g_tbl_code_key1  CONSTANT C_S9903Q.tbl_code_key1  := C_S9903Q.g_tbl_code_key1;    -- コードキー1
  /**/ g_tbl_code_key2  CONSTANT C_S9903Q.tbl_code_key2  := C_S9903Q.g_tbl_code_key2;    -- コードキー2
  /**/
  /**/ --【共通情報】
  /**/ g_sub_program_name          CHAR(30)       := NULL;         -- 実行中サブプログラム名
  /**/ g_sys_info                  C_S9910Q.rec_sys_info;          -- システム共通情報
  /**/ g_exe_timestamp             TIMESTAMP      := NULL;         -- 実行時間記録用の変数
  /**/ 
  /**/ --【各プロシージャで使用する変数】
  /**/ g_buffer                    VARCHAR2(1024) := NULL;         -- 作業領域
  /**/ g_debug_buffer              VARCHAR2(2048) := NULL;         -- デバッグ情報
  /**/ g_peve_date                 DATE           := NULL;         -- peve業務日付
  /**/ g_exe_user_id               c_s104d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/
  
  /* 共通定義の使い方 */
  --【定数の参照】
  --    使用例  g_msg_id('c_msg_id_W0130').val ・W0130のメッセージIDが取得できます。
  --    使用例  g_const_char('定数名').val     ・文字型の定数が取得できます。
  --            g_tbl_code_key1('定数名').val  ・汎用マスターのコードキー１が取得できます。
  --【各プロシージャで使用する変数】
  --    g_buffer       := '文字列';       ・出力するメッセージを記述します。
  --    g_debug_buffer := '文字列';       ・デバッグ情報として出力したい内容を記述します。
  --    g_peve_date                       ・業務日付が入っています。
  --    g_exe_user_id                     ・ユーザIDが入っています。。
  --    g_is_err                          ・エラー判定で使用する共通変数です。
  --       使用例
  --          g_is_err := ( A IS NULL );  ・AがNULLならエラーにする（)内の結果がTRUE、FALSEで返されます。
  --          IF g_is_err THEN
  --             エラー処理
  --          END IF;
  --       ※IF文の判定条件の書き方
  --         ①プロシージャ毎に変数を定義(複数作成してもよいが、プロシージャ毎に1からの連番で付与すること)
  --             v_is_true1             BOOLEAN       := FALSE;            -- IF判定フラグ①
  --             v_is_true2             BOOLEAN       := FALSE;            -- IF判定フラグ②
  --         ②判定条件をIF文の直前に記述する
  --             -- IF文の条件判定(記述例）
  --             v_is_true1 := ( 値A = 値B );     ※判定①
  --             IF NOT v_is_true1 THEN
  --               v_is_true2 := ( 値A < 値B );   ※判定②
  --             END IF;
  --             -- 上記の判定結果を元に処理
  --             IF v_is_true1 THEN
  --                判定①がTRUEの場合の処理
  --             ELSIF v_is_true2 THEN
  --                判定②がTRUEの場合の処理
  --             END IF;
  --
  -- 【インプットパラメタを設定する変数】
  --    使用例   g_tbl_input_param(1).key          := '会社コード(p_ccn)';   ・項目名を設定します。
  --             g_tbl_input_param(1).value        := p_ccn;                 ・パラメタの値を設定します。※文字列に変換すること
  --             g_tbl_input_param(1).not_null_flg := TRUE;                  ・必須チェックを行うか設定します。
  --             ※添え字は1からの連番を直接記述してください。
  /***************************************************************************************************************/
  
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_yes_flg                   CONSTANT VARCHAR2(30)  := g_const_char('c_yes_flg').val;
  c_null_string               CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;   -- 空文字
  c_item_rev_connect          CONSTANT CHAR(1)       := '-';                                        -- 品目と版数をつなぐ文字
  
  -- TOPICS連携の送信フォルダ取得
  c_mas_loc_all               CONSTANT VARCHAR2(3)            := g_const_char('c_all').val;                             -- MAS_LOC
  c_code_key1                 CONSTANT c_x107d.code_key1%TYPE := g_tbl_code_key1('c_topics_link_dir_key1').val;         -- 汎用マスタ    ：コードキー１
  c_div_no                    CONSTANT c_a120d.div_no%TYPE    := g_tbl_div_no('c_div_topics_kankyo_no').val;            -- 区分明細マスタ：区分コード
  
  -- TOPICS連携用の固定文字
  c_update_txt                CONSTANT CHAR(1)       := g_const_char('c_topics_update_string').val;
  c_topics_null_string        CONSTANT CHAR(1)       := g_const_char('c_topics_blank_string').val;
  
  -- メンテナンス区分
  c_mente_kbn_none            CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_none').val;
  c_mente_kbn_add             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_add').val;
  c_mente_kbn_del             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_del').val;
  c_mente_kbn_upd             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_upd').val;
  c_mente_kbn_bat_add         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_add').val;
  c_mente_kbn_bat_del         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_del').val;
  c_mente_kbn_bat_upd         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_upd').val;
  
  -- かんばん起動管理テーブルのステータス
  c_status_run                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_run').val;   -- 実行中
  c_status_err                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_err').val;   -- 異常終了
  c_status_end                CONSTANT VARCHAR2(1)   := g_const_char('c_kanban_status_end').val;   -- 完了(取消も含む）
  
  -- 適用終了日の最大
  c_max_date                  CONSTANT DATE          := TO_DATE(g_const_char('g_max_date').val,'YYYY/MM/DD');
  
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- TOPICS連携対象の送信ファイルフォルダ一覧
  CURSOR cur_topics_link(
      x_ccn            c_x107d.ccn%TYPE        -- 会社コード
  )
  IS
    SELECT
        div_dtl.free_alpha1         AS topics_mas_loc     -- TOPICS連携用マスタロケーション
      , code_mst.code_key2          AS kankyo_no          -- TOPICS環境識別番号
      , code_mst.characters_long1   AS send_dir           -- TOPICS連携用の送信ファイルフォルダ名
      ,    g_const_char('c_topics_file_maisu').val        -- ファイル名： マスタ名
        || code_mst.code_key2                             --            + TOPICS環境識別番号
        || g_const_char('c_topics_file_ext').val          --            + 拡張子
                                    AS  file_name
    FROM
      c_x107d code_mst            /** [汎用マスタ] **/
      INNER JOIN  c_a120d div_dtl /** [区分明細マスタ] **/
        ON  code_mst.ccn       = div_dtl.ccn           -- 会社コード
       AND  code_mst.code_key2 = div_dtl.div_dtl_no    -- コードキー2(区分明細コード)
    WHERE
           code_mst.ccn        = x_ccn           -- 会社コード
      AND  code_mst.mas_loc    = c_mas_loc_all   -- マスタロケーション
      AND  code_mst.code_key1  = c_code_key1     -- コードキー１
      AND  div_dtl.div_no      = c_div_no        -- 区分コード
    ORDER BY
        div_dtl.free_alpha1  ASC
  ;
  
  -- テキストファイル出力対象を取得するカーソル定義
  CURSOR cur_output_data(
      x_mas_loc        c_s103d.mas_loc%TYPE        -- マスタロケーション
  )
  IS
    SELECT
        mst1.ccn                           -- 会社コード
      , mst1.vendor                        -- 仕入先コード
      , mst1.ven_loc                       -- 仕入先LOC
      , mst1.factory_div                   -- 仕入先工区
      , mst1.recv                          -- 受入
      , mst1.ship_loc                      -- 出荷場
      , mst1.effbeg_date                   -- 適用開始日
      , mst1.item                          -- 品目
      , mst1.revision                      -- 版数
      , mst1.kanban_qty                    -- 次回設定枚数
      , mst1.product_qty                   -- 次回設定数量
      , mst2.delv                          -- 納入先
      , mst2.delv_factory_div              -- 納入先工区
      , mst2.unif_num                      -- 背番号
      , mst2.acm_qty                       -- 収容数
      , mst2.ruibetsu                      -- 類別
      , mst4.cust_supplied                 -- 自支給区分
    FROM
      c_s102d  mst1             /* 手配かんばん設定枚数マスタ */
      INNER JOIN c_s101d  mst2  /* 手配マスタ */
       ON   mst2.ccn         = mst1.ccn            -- 会社コード
       AND  mst2.vendor      = mst1.vendor         -- 仕入先コード
       AND  mst2.ven_loc     = mst1.ven_loc        -- 仕入先LOC
       AND  mst2.factory_div = mst1.factory_div    -- 仕入先工区
       AND  mst2.recv        = mst1.recv           -- 受入
       AND  mst2.ship_loc    = mst1.ship_loc       -- 出荷場
       AND  mst2.item        = mst1.item           -- 品目
       AND  mst2.revision    = mst1.revision       -- 版数
       AND  mst1.effbeg_date BETWEEN mst2.effbeg_date AND mst2.effend_date
      INNER JOIN c_s103d mst3  /*手配仕入先マスタ */
       ON   mst3.ccn         = mst1.ccn            -- 会社コード
       AND  mst3.vendor      = mst1.vendor         -- 仕入先コード
       AND  mst3.ven_loc     = mst1.ven_loc        -- 仕入先LOC
       AND  mst3.factory_div = mst1.factory_div    -- 仕入先工区
       AND  mst3.recv        = mst1.recv           -- 受入
       AND  mst2.effbeg_date BETWEEN mst3.effbeg_date AND mst3.effend_date
      INNER JOIN itccnadd mst4  /*品目マスタ追加情報 */
       ON   mst4.ccn         = mst2.ccn            -- 会社コード
       AND  mst4.item        = mst2.item           -- 品目
       AND  mst4.revision    = mst2.revision       -- 版数
    WHERE
           mst1.ment_div IN ( c_mente_kbn_bat_add)
      AND  mst3.mas_loc  LIKE x_mas_loc || '%'
  ;
  
  -- かんばん設定枚数計算結果(SELECT)
  CURSOR cur_kanban_data
  IS
     SELECT
         trn.ccn                                  -- 会社コード
       , trn.vendor                               -- 仕入先コード
       , trn.ven_loc                              -- 仕入先LOC
       , trn.factory_div                          -- 仕入先工区
       , trn.recv                                 -- 受入
       , trn.ship_loc                             -- 出荷場
       , trn.item                                 -- 品目
       , trn.revision                             -- 版数
       , CASE WHEN trn.start_date < g_peve_date   -- 適用開始日
           THEN  g_peve_date
           ELSE  trn.start_date
         END          AS effbeg_date
       , c_max_date   AS effend_date              -- 適用終了日
       , trn.kan_qty                              -- かんばん設定枚数(計算値)
       , trn.kan_qty * trn.acm_qty AS acm_qty     -- 収容数
       , trn.calc_yymm                            -- 設定枚数計算年月
       , trn.calc_revision                        -- 設定枚数計算版数
       , NVL(mst2.kanban_qty, 0)   AS old_kan_qty -- 過去の設定枚数
     FROM
       c_s202d  trn  --[かんばん設定枚数計算結果]
       INNER JOIN c_s101d  mst1       -- [手配マスタ]
        ON  mst1.ccn         =  trn.ccn                  -- 会社コード
       AND  mst1.vendor      =  trn.vendor               -- 仕入先
       AND  mst1.ven_loc     =  trn.ven_loc              -- 仕入先ロケーション
       AND  mst1.factory_div =  trn.factory_div          -- 仕入先コード
       AND  mst1.recv        =  trn.recv                 -- 受入
       AND  mst1.ship_loc    =  trn.ship_loc             -- 出荷場
       AND  mst1.item        =  trn.item                 -- 品目
       AND  mst1.revision    =  trn.revision             -- 版数
       AND  trn.start_date BETWEEN  mst1.effbeg_date     -- 適用開始日
                               AND  mst1.effend_date
       LEFT OUTER JOIN c_s102d  mst2  -- [手配かんばん設定枚数]
        ON  mst2.ccn         =  trn.ccn                  -- 会社コード
       AND  mst2.vendor      =  trn.vendor               -- 仕入先
       AND  mst2.ven_loc     =  trn.ven_loc              -- 仕入先ロケーション
       AND  mst2.factory_div =  trn.factory_div          -- 仕入先コード
       AND  mst2.recv        =  trn.recv                 -- 受入
       AND  mst2.ship_loc    =  trn.ship_loc             -- 出荷場
       AND  mst2.item        =  trn.item                 -- 品目
       AND  mst2.revision    =  trn.revision             -- 版数
       AND  ( mst2.effbeg_date IS NULL 
              OR
              mst2.effbeg_date = ( SELECT
                                     MAX( sub1.effbeg_date )
                                   FROM
                                     c_s102d sub1
                                   WHERE
                                         sub1.ccn         =  mst2.ccn            -- 会社コード
                                     AND sub1.vendor      =  mst2.vendor         -- 仕入先
                                     AND sub1.ven_loc     =  mst2.ven_loc        -- 仕入先ロケーション
                                     AND sub1.factory_div =  mst2.factory_div    -- 仕入先コード
                                     AND sub1.recv        =  mst2.recv           -- 受入
                                     AND sub1.ship_loc    =  mst2.ship_loc       -- 出荷場
                                     AND sub1.item        =  mst2.item           -- 品目
                                     AND sub1.revision    =  mst2.revision       -- 版数
                                     AND sub1.link_date   IS NOT NULL           -- TOPICS連携日
                                  )
           )
      WHERE
            trn.link_date IS NULL
       /* ① システム日付以前の適用開始日でTOPICS連携対象となるデータ(連携忘れのデータ) */
       /*    【条件】TOPICS連携前 かつ システム日付以前の適用開始日(直近) と一致 */
      AND (
             (   trn.ccn          -- 会社コード
               , trn.vendor       -- 仕入先コード
               , trn.ven_loc      -- 仕入先LOC
               , trn.factory_div  -- 仕入先工区
               , trn.recv         -- 受入
               , trn.ship_loc     -- 出荷場
               , trn.item         -- 品番
               , trn.revision     -- 版数
               , trn.start_date   -- 計算期間開始日
             ) 
             IN 
             ( SELECT
                  sub_mst1.ccn
                , sub_mst1.vendor
                , sub_mst1.ven_loc 
                , sub_mst1.factory_div
                , sub_mst1.recv
                , sub_mst1.ship_loc
                , sub_mst1.item
                , sub_mst1.revision
                , MAX( sub_mst1.start_date)  -- 直近の計算期間開始日
               FROM
                 c_s202d  sub_mst1
               WHERE
                     sub_mst1.link_date  IS NULL         -- TOPICS連携開始日
                 AND sub_mst1.start_date <= g_peve_date  -- 計算期間開始日 /*to_date(20171015,'YYYYMMDD')*/
               GROUP BY
                   sub_mst1.ccn
                 , sub_mst1.vendor
                 , sub_mst1.ven_loc
                 , sub_mst1.factory_div
                 , sub_mst1.recv
                 , sub_mst1.ship_loc
                 , sub_mst1.item
                 , sub_mst1.revision
              )
              /* または */
              /* ② システム日付以降の適用開始日でTOPICS連携対象となるデータ(当日を含む予約データ)                     */
              /*    【条件】A: TOPICS連携前 かつ システム日付以降の適用開始日(直近) と一致                             */
              /*            B: ※但し、TOPICS連携前のデータがシステム日付より前の適用開始日で 存在する場合は「対象外」 */ 
              /*            C:         システム日付以降の適用開始日でTOPICS連携済が存在する場合は「対象外」            */
              OR
              (   trn.ccn         -- 会社コード
                , trn.vendor      -- 仕入先コード
                , trn.ven_loc     -- 仕入先LOC
                , trn.factory_div -- 仕入先工区
                , trn.recv        -- 受入
                , trn.ship_loc    -- 出荷場
                , trn.item        -- 品番
                , trn.revision    -- 版数
                , trn.start_date  -- 計算期間開始日
              )
              IN 
              ( SELECT
                   sub_mst2.ccn
                 , sub_mst2.vendor
                 , sub_mst2.ven_loc 
                 , sub_mst2.factory_div
                 , sub_mst2.recv
                 , sub_mst2.ship_loc
                 , sub_mst2.item
                 , sub_mst2.revision
                 , MIN( sub_mst2.start_date)  -- 当日以降で直近の計算期間開始日
                FROM
                  c_s202d  sub_mst2
                WHERE 
                  -- ②条件A
                      sub_mst2.link_date  IS NULL          -- TOPICS連携開始日           
                  AND sub_mst2.start_date >= g_peve_date   -- 計算期間開始日 /*to_date(20171015,'YYYYMMDD')*/
                  -- ②条件B 対象外データ
                  AND NOT EXISTS ( SELECT  1
                                     FROM  c_s202d  sub_mst3
                                    WHERE  sub_mst3.ccn         = sub_mst2.ccn          -- 会社コード
                                      AND  sub_mst3.vendor      = sub_mst2.vendor       -- 仕入先コード
                                      AND  sub_mst3.ven_loc     = sub_mst2.ven_loc      -- 仕入先LOC
                                      AND  sub_mst3.factory_div = sub_mst2.factory_div  -- 仕入先工区
                                      AND  sub_mst3.recv        = sub_mst2.recv         -- 受入
                                      AND  sub_mst3.ship_loc    = sub_mst2.ship_loc     -- 出荷場
                                      AND  sub_mst3.item        = sub_mst2.item         -- 品目
                                      AND  sub_mst3.revision    = sub_mst2.revision     -- 版数
                                      AND  sub_mst3.link_date   IS NULL                 -- TOPICS連携開始日
                                      AND  sub_mst3.start_date  <= g_peve_date          -- 適用開始日 /*to_date(20171015,'YYYYMMDD')*/
                                   GROUP BY
                                       sub_mst3.ccn         -- 会社コード
                                     , sub_mst3.vendor      -- 仕入先コード
                                     , sub_mst3.ven_loc     -- 仕入先LOC
                                     , sub_mst3.factory_div -- 仕入先工区
                                     , sub_mst3.recv        -- 受入
                                     , sub_mst3.ship_loc    -- 出荷場
                                     , sub_mst3.item        -- 品目
                                     , sub_mst3.revision    -- 版数
                                 )
                  -- ②条件C 対象外データ
                  AND NOT EXISTS ( SELECT  1
                                     FROM  c_s202d  sub_mst4
                                    WHERE  sub_mst4.ccn         = sub_mst2.ccn            -- 会社コード
                                      AND  sub_mst4.vendor      = sub_mst2.vendor         -- 仕入先
                                      AND  sub_mst4.ven_loc     = sub_mst2.ven_loc        -- 仕入先ロケーション
                                      AND  sub_mst4.factory_div = sub_mst2.factory_div    -- 仕入先コード
                                      AND  sub_mst4.recv        = sub_mst2.recv           -- 受入
                                      AND  sub_mst4.ship_loc    = sub_mst2.ship_loc       -- 出荷場
                                      AND  sub_mst4.item        = sub_mst2.item           -- 品目
                                      AND  sub_mst4.revision    = sub_mst2.revision       -- 版数
                                      AND  sub_mst4.start_date  > g_peve_date             -- 適用開始日 /*to_date(20171015,'YYYYMMDD')*/
                                      AND  sub_mst4.link_date   IS NOT NULL               -- TOPICS連携開始日
                                   GROUP BY
                                       sub_mst4.ccn         -- 会社コード
                                     , sub_mst4.vendor      -- 仕入先コード
                                     , sub_mst4.ven_loc     -- 仕入先LOC
                                     , sub_mst4.factory_div -- 仕入先工区
                                     , sub_mst4.recv        -- 受入
                                     , sub_mst4.ship_loc    -- 出荷場
                                     , sub_mst4.item        -- 品目
                                     , sub_mst4.revision    -- 版数
                                 )
                GROUP BY
                    sub_mst2.ccn
                  , sub_mst2.vendor
                  , sub_mst2.ven_loc
                  , sub_mst2.factory_div
                  , sub_mst2.recv
                  , sub_mst2.ship_loc
                  , sub_mst2.item
                  , sub_mst2.revision
             )
           )
     ;
  
  -- カーソルの取得結果を格納するテーブル（TOPICS連携対象の送信ファイルフォルダ一覧の取得結果）
  TYPE tbl_cur_link_type IS TABLE OF cur_topics_link%ROWTYPE INDEX BY PLS_INTEGER;
  g_tbl_topics_link_result  tbl_cur_link_type;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
  );
  
  -- バッチロック制御テーブルの確認処理
  FUNCTION fn_chk_bat_locktbl(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
  )RETURN BOOLEAN;
  
  -- バッチロック制御テーブル開始処理
  PROCEDURE pr_bat_lock_start(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- かんばん設定枚数登録一時ファイルの存在確認
  PROCEDURE pr_chk_topics_link_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS連携開始処理
  PROCEDURE pr_topics_link_start(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS送信対象データ作成処理
  PROCEDURE pr_create_data(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPOICS連携済データ削除処理
  PROCEDURE pr_delete_data(
      p_rec                IN  cur_kanban_data%ROWTYPE  -- 連携対象レコード
  );
  
  -- かんばん設定枚数計算結果（過去データ）更新処理
  PROCEDURE pr_update_calc_old_data(
      p_rec                IN  cur_kanban_data%ROWTYPE
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
 );
  
  -- TOPICS連携ファイル作成処理
  PROCEDURE pr_create_topics_link_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS送信バッチ呼出
  PROCEDURE pr_call_send_topics_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  -- TOPICS連携終了処理
  PROCEDURE pr_topics_link_end(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS連携ファイルを削除する
  PROCEDURE pr_del_topics_file;
  
  -- バッチロック制御テーブル終了処理
  PROCEDURE pr_bat_lock_end(
      p_ccn                IN     VARCHAR2    -- IN  会社コード
    , p_out_message_cd     IN OUT VARCHAR2    -- IN OUT メッセージコード
    , p_out_result         IN OUT VARCHAR2    -- IN OUT 処理結果コード
    , p_out_exe_flg        OUT    BOOLEAN     -- OUT 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばん設定枚数変更連携
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0504q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : ジョブコード- 
    p_batch_date              : バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : ログディレクトリ
    p_user_id                 : ユーザID
    p_ccn                     : 会社コード
    p_out_message_cd          : メッセージコード
    p_out_result              : 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0504q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s0504q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_out_message_cd
                      , p_out_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN  COMMIT;
               ELSE  ROLLBACK;
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0504q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばん設定枚数変更連携
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0504q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_out_message_cd          : OUT メッセージコード
    p_out_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0504q_sub_main(
    p_job_code                IN  VARCHAR2
  , p_batch_date              IN  VARCHAR2
  , p_log_directory           IN  VARCHAR2
  , p_user_id                 IN  VARCHAR2
  , p_ccn                     IN  VARCHAR2
  , p_out_message_cd          OUT VARCHAR2
  , p_out_result              OUT VARCHAR2
)
IS
  v_is_true    BOOLEAN := FALSE;
BEGIN
  /*******共通定義(変更禁止）*******************/
  /**/  -- グローバル変数(入力パラメタ)初期化
  /**/  g_tbl_input_param.DELETE;
  /**/  g_exe_user_id := NULL;
  /**/  -- peve業務日付の取得とユーザIDの設定
  /**/  g_peve_date   := C_S9910Q.fn_get_peve_date(p_ccn);
  /**/  g_exe_user_id := p_user_id;
  /**/  -- 共通初期化処理と処理開始呼出
  /**/  C_S9910Q.pr_call_init( g_sys_info, p_ccn, p_batch_date, p_log_directory, c_program_name, p_job_code, g_sub_program_name, g_const_char('c_log_type_date').val);
  /**/  C_S9910Q.pr_call_start( g_sys_info, c_call_procedure_sub_name, g_exe_timestamp, g_peve_date);
  /********************************************/
  
  -- パラメタ追加
  g_tbl_input_param(1).key          := 'ジョブコード[p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日[p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ[p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;
  
  g_tbl_input_param(4).key          := 'ユーザID[p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード[p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN
     -- 主処理
     pr_main(  p_ccn              -- 会社コード
             , p_out_message_cd   -- メッセージコード
             , p_out_result       -- 処理結果コード
            );
  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result, g_peve_date);
  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_out_message_cd, p_out_result);
    RETURN;
END pr_s0504q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 追加/変更されたかんばん設定枚数マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn              IN  VARCHAR2
  , p_out_message_cd   OUT VARCHAR2
  , p_out_result       OUT VARCHAR2
)
IS
  v_exe_flg    BOOLEAN := FALSE;       -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_exception             EXCEPTION;   -- ユーザ定義のEXCEPTION
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- □バッチロック制御チェック処理
  v_exe_flg := fn_chk_bat_locktbl(p_ccn);
  IF NOT v_exe_flg THEN 
    p_out_message_cd := g_msg_id('c_msg_id_W1272').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN; 
  END IF;
  
  -- □バッチロック制御テーブル更新処理(開始)
  pr_bat_lock_start(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN RETURN; 
  END IF;
  
  FOR i IN 1..1
  LOOP
    -- ■TOPICS連携ファイルの存在チェック
    pr_chk_topics_link_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■送信対象データ作成処理
    pr_create_data(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携開始処理
    pr_topics_link_start(p_ccn, p_out_message_cd, p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携ファイル作成処理
    pr_create_topics_link_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS送信バッチ呼出
    pr_call_send_topics_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携終了処理
    pr_topics_link_end( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
  END LOOP;
  
  -- □バッチロック制御テーブル更新処理(終了)
  pr_bat_lock_end(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    RAISE v_exception;
  END IF;
  
  -- 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN v_exception THEN
    -- TOPICSサーバ送信処理失敗
    RAISE;
  WHEN OTHERS THEN
    -- 上記以外のエラー
    -- □バッチロック制御テーブル更新処理(終了)
    pr_bat_lock_end(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : バッチロック制御チェック処理
  概要   : バッチロック制御テーブルを参照し、処理中でないか判定する。
  名前   : fn_chk_bat_locktbl
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  戻り値
    TRUE:処理中でない(実行可能)   FALSE:処理中(実行不可)
*******************************************************************************/
FUNCTION fn_chk_bat_locktbl(
    p_ccn                IN  VARCHAR2
)RETURN BOOLEAN
IS
  v_runflg       c_s105d.run_flg%TYPE  := NULL;             -- 実行中フラグ(取得値)
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_chk_bat_locktbl', g_exe_timestamp);
  
  -- バッチロック制御テーブルの確認
  SELECT 
    trn.run_flg
  INTO
    v_runflg
  FROM
    c_s105d  trn
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
    AND trn.run_flg = c_yes_flg
  ;
  
  /*** -- DEBUG -- ***/
  g_debug_buffer := '◆バッチ処理実行中◆';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  /*** -- DEBUG -- ***/
  
  -- 正常終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  -- 取得できた場合は、バッチ処理実行中なのでFALSEを返す
  RETURN FALSE;
  
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 取得件数が0件:バッチ処理を行っていない為、TRUEを返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
    RETURN TRUE;
  WHEN OTHERS THEN
    RAISE;
END fn_chk_bat_locktbl;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック開始処理
  概要   : バッチロック制御テーブルを実行中で更新する。
  名前   : pr_bat_lock_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_start(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_start', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  BEGIN
    -- ①バッチロック制御テーブルの更新
    UPDATE c_s105d trn
    SET   
        trn.run_flg        = c_yes_flg                                      -- 実行中フラグ(Y)
      , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
      , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
      , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
      , trn.update_program = c_program_name                                 -- データ更新元プログラム
      , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
    WHERE
          trn.ccn     = p_ccn
      AND trn.bat_id  = c_bat_id
    ;
  EXCEPTION
    WHEN OTHERS THEN
      p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
      p_out_result     := g_const_char('c_result_error').val;
      RETURN;
  END;
  
  v_is_true := (SQL%ROWCOUNT > 0);
  IF v_is_true THEN
     -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]更新(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  ELSE
    -- ②更新が空振りの場合はデータを追加
    BEGIN
       INSERT INTO c_s105d trn
       (   trn.ccn                  -- 会社コード
         , trn.bat_id               -- バッチID
         , trn.run_flg              -- 実行中フラグ
         , trn.lock_date            -- タイムスタンプ日付
         , trn.lock_time            -- タイムスタンプ時刻
         , trn.insert_dtm           -- データ登録日時
         , trn.insert_program       -- データ登録元プログラム
         , trn.insert_id            -- データ登録元リソース
         , trn.update_dtm           -- データ更新日時
         , trn.update_program       -- データ更新元プログラム
         , trn.update_id            -- データ更新元リソース
       )VALUES(
           p_ccn
         , c_bat_id
         , c_yes_flg
         , TRUNC(SYSDATE)
         , TO_CHAR(SYSDATE , 'HH24MISS')
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
       );
    EXCEPTION
      WHEN OTHERS THEN
        p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
        p_out_result     := g_const_char('c_result_error').val;
        RETURN;
    END;
    -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]追加(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  END IF;
 
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック終了処理
  概要   : バッチロック制御テーブルを処理終了で更新する。
  名前   : pr_bat_lock_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN     会社コード
    p_out_message_cd   : IN OUT メッセージコード
    p_out_result       : IN OUT 処理結果コード
    p_out_exe_flg      : OUT    処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_end(
    p_ccn                IN     VARCHAR2
  , p_out_message_cd     IN OUT VARCHAR2
  , p_out_result         IN OUT VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
 v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_end', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- バッチロック制御テーブルの更新
  UPDATE c_s105d trn
  SET
      trn.run_flg        = c_null_string                                  -- 処理終了(ブランク)
    , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
    , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
    , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
    , trn.update_program = c_program_name                                 -- データ更新元プログラム
    , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
  ;
  
  -- 処理件数を出力
  g_buffer := '      ■バッチロック制御[C_S105D]更新(終了)件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 前処理の結果に応じて戻り値を判定する
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    p_out_exe_flg    := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  ELSE
    -- メッセージコードと処理結果は、前処理で異常終了した結果をそのまま返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  END IF;
  
  -- 処理終了
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_end;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 設定枚数登録一時ファイルの存在確認
  概要   : TOPICS連携対象フォルダを参照し、連携前のファイルが残っていないか確認する。
  名前   : pr_chk_topics_link_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_chk_topics_link_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_exist_flg    BOOLEAN := FALSE;         -- 連携ファイル存在フラグ
  v_cur_rec      cur_topics_link%ROWTYPE;  -- カーソルの結果を格納するレコード
  v_file_size    NUMBER  := 0;
  v_block_size   NUMBER  := 0;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_chk_topics_link_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  g_is_err      := FALSE;
  
  -- TOPICS連携ファイルの存在確認
  OPEN cur_topics_link( p_ccn );
  LOOP
    -- カーソルから１行取り出す(取り出せなかったら処理を終了する）
    FETCH cur_topics_link INTO v_cur_rec; 
    EXIT WHEN  cur_topics_link%NOTFOUND;
    
    -- レコードチェック
    g_is_err := (    ( c_null_string = NVL(v_cur_rec.topics_mas_loc, c_null_string ) )
                  OR ( c_null_string = NVL(v_cur_rec.kankyo_no,      c_null_string ) )
                  OR ( c_null_string = NVL(v_cur_rec.send_dir,       c_null_string ) )
                );
    IF g_is_err THEN
       -- エラーメッセージ出力
       g_buffer := '■エラー マスタに未設定項目があります。';
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    TOPICS連携用MAS_LOC(自由項目英字１) : ' || v_cur_rec.topics_mas_loc;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    環境識別番号(コードキー２)          : ' || v_cur_rec.kankyo_no;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    送信ファイルフォルダ名              : ' || v_cur_rec.send_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       EXIT;
    END IF;
    
    /*** -- DEBUG -- ***/
    g_debug_buffer := '    マスタロケーション     : ' || v_cur_rec.topics_mas_loc;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '    環境識別番号           : ' || v_cur_rec.kankyo_no;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '    送信ファイルフォルダ名 : ' || v_cur_rec.send_dir;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    g_debug_buffer := '    ファイル名             : ' || v_cur_rec.file_name;
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    /*** -- DEBUG -- ***/
    
    -- 送信ファイルフォルダにファイルが存在しているかチェックする。
    UTL_FILE.FGETATTR( v_cur_rec.send_dir, v_cur_rec.file_name, v_exist_flg ,v_file_size , v_block_size);
    IF v_exist_flg THEN    -- ファイルが存在していたら処理を終了
      /*** -- DEBUG -- ***/
      g_debug_buffer := '    ◆送信ファイルフォルダにファイルが存在します';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
      /*** -- DEBUG -- ***/
      EXIT;
    END IF;
    -- 取得結果を格納
    g_tbl_topics_link_result(cur_topics_link%ROWCOUNT) := v_cur_rec;
  END LOOP;
  CLOSE cur_topics_link;
  
  -- 取得件数の確認
  IF NOT g_is_err THEN
    g_is_err := g_tbl_topics_link_result.COUNT = 0;
  END IF;
  
  /** 処理結果判定 **/
  -- マスタに未設定項目がある または カーソル取得結果が0件
  IF g_is_err THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0316').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  -- 送信ファイルが存在していないか判定
  ELSIF v_exist_flg THEN
    p_out_message_cd := g_msg_id('c_msg_id_W1272').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
    
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF (cur_topics_link%ISOPEN) THEN  -- カーソルが開いていたら
       CLOSE cur_topics_link;         -- カーソルを閉じる
    END IF; 
    RAISE;
END pr_chk_topics_link_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信対象データ作成処理
  概要   : かんばん設定枚数計算結果マスタから、TOPICS未連携データを取得する。
  名前   : pr_create_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_create_data(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_rec_count     NUMBER(5) := 0;
  v_all_rec_count NUMBER(5) := 0;
BEGIN
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_create_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  FOR rec IN cur_kanban_data
  LOOP

    -- 過去の設定枚数と異なる場合のみマスタを洗替
    IF rec.old_kan_qty != rec.kan_qty THEN
      
      -- 連携対象データの削除
      pr_delete_data(rec);
      
      -- 新しい連携データを追加
      INSERT INTO c_s102d
      (   ccn                                      -- 会社コード
        , vendor                                   -- 仕入先コード
        , ven_loc                                  -- 仕入先LOC
        , factory_div                              -- 仕入先工区
        , recv                                     -- 受入
        , ship_loc                                 -- 出荷場
        , item                                     -- 品目
        , revision                                 -- 版数
        , effbeg_date                              -- 適用開始日
        , effend_date                              -- 適用終了日
        , kanban_qty                               -- 次回設定枚数
        , product_qty                              -- 次回設定数量
        , calc_yymm                                -- 設定枚数計算年月
        , calc_revision                            -- 設定枚数計算版数
        , ment_div                                 -- メンテナンス区分
        , lock_date                                -- タイムスタンプ日付
        , lock_time                                -- タイムスタンプ時刻
        , insert_dtm                               -- データ登録日時
        , insert_program                           -- データ登録元プログラム
        , insert_id                                -- データ登録元リソース
        , update_dtm                               -- データ更新日時
        , update_program                           -- データ更新元プログラム
        , update_id                                -- データ更新元リソース
      )
      -- かんばん設定枚数計算結果(SELECT)
      VALUES(
          rec.ccn                                  -- 会社コード
        , rec.vendor                               -- 仕入先コード
        , rec.ven_loc                              -- 仕入先LOC
        , rec.factory_div                          -- 仕入先工区
        , rec.recv                                 -- 受入
        , rec.ship_loc                             -- 出荷場
        , rec.item                                 -- 品目
        , rec.revision                             -- 版数
        , rec.effbeg_date                          -- 適用開始日
        , rec.effend_date                          -- 適用終了日
        , rec.kan_qty                              -- かんばん設定枚数(計算値)
        , rec.acm_qty                              -- 収容数
        , rec.calc_yymm                            -- 設定枚数計算年月
        , rec.calc_revision                        -- 設定枚数計算版数
        , c_mente_kbn_add                                -- メンテナンス区分
        , TRUNC(SYSDATE)                                 -- タイムスタンプ日付
        , TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ登録日時
        , c_program_name                                 -- データ登録元プログラム
        , g_exe_user_id                                  -- データ登録元リソース
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , c_program_name                                 -- データ更新元プログラム
        , g_exe_user_id                                  -- データ更新元リソース
      );
      v_rec_count := v_rec_count + 1;
    END IF;
    
    -- かんばん設定枚数計算結果の過去データがある場合は連携済扱いにする
    -- ※連携対象外データも更新の対象とする
    pr_update_calc_old_data(rec, p_out_message_cd, p_out_result, p_out_exe_flg );
    IF p_out_exe_flg = FALSE THEN
      RETURN;
    END IF;

    v_all_rec_count := v_all_rec_count + 1;
    
  END LOOP;
  
  -- 処理件数を出力
  g_buffer := '  ■連携対象データ作成件数  [C_S102D]：' || TO_CHAR(v_rec_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  g_buffer := '  ■過去データ連携済更新件数[C_S202D]：' || TO_CHAR(v_all_rec_count - v_rec_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0312').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_create_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 送信対象データ削除処理
  概要   : かんばん設定枚数計算結果マスタから、TOPICS連携済データを削除する。
  名前   : pr_delete_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec              : IN  連携対象レコード
*******************************************************************************/
PROCEDURE pr_delete_data(
    p_rec                IN  cur_kanban_data%ROWTYPE
)
IS
BEGIN
  
  DELETE FROM c_s102d
  WHERE
        ccn          = p_rec.ccn                           -- 会社コード
    AND vendor       = p_rec.vendor                        -- 仕入先コード
    AND ven_loc      = p_rec.ven_loc                       -- 仕入先LOC
    AND factory_div  = p_rec.factory_div                   -- 仕入先工区
    AND recv         = p_rec.recv                          -- 受入
    AND ship_loc     = p_rec.ship_loc                      -- 出荷場
    AND effbeg_date >= g_peve_date                         -- 適用開始日（業務日付の当日移行）
    AND item         = p_rec.item                          -- 品目
    AND revision     = p_rec.revision                      -- 版数
  ;

  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_delete_data;



/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん設定枚数計算結果（過去データ）更新処理
  概要   : かんばん設定枚数計算結果の過去の連携対象データをTOPICS連携済
           にする。
  名前   : pr_update_calc_old_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec              : IN  連携対象レコード
*******************************************************************************/
PROCEDURE pr_update_calc_old_data(
    p_rec                IN  cur_kanban_data%ROWTYPE
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_update_calc_old_data', g_exe_timestamp);
  p_out_exe_flg := FALSE;

  UPDATE c_s202d
     SET  link_date      = g_peve_date                                    -- TOPICS連携日
        , lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
        , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
        , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , update_program = c_program_name                                 -- データ更新元プログラム
        , update_id      = g_exe_user_id                                  -- データ更新元リソース
   WHERE
        ccn          = p_rec.ccn                           -- 会社コード
    AND vendor       = p_rec.vendor                        -- 仕入先コード
    AND ven_loc      = p_rec.ven_loc                       -- 仕入先LOC
    AND factory_div  = p_rec.factory_div                   -- 仕入先工区
    AND recv         = p_rec.recv                          -- 受入
    AND ship_loc     = p_rec.ship_loc                      -- 出荷場
    AND start_date  <= p_rec.effbeg_date                   -- 計算開始日（送信対象の開始日より前）
    AND item         = p_rec.item                          -- 品目
    AND revision     = p_rec.revision                      -- 版数
    AND link_date    IS NULL                               -- 過去データで未連携
  ;

 -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);

  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0295').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_update_calc_old_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携開始処理
  概要   : TOPICS連携開始処理をする。
  名前   : pr_topics_link_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_topics_link_start(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count NUMBER(5) := 0;     -- 更新件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_topics_link_start', g_exe_timestamp);
  p_out_exe_flg := FALSE;

  -- 手配かんばん設定枚数マスタの更新
  UPDATE  c_s102d  mst1
     SET  mst1.ment_div       = c_mente_kbn_bat_add    -- メンテナンス区分
        , mst1.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
        , mst1.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
        , mst1.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , mst1.update_program = c_program_name                                 -- データ更新元プログラム
        , mst1.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
    mst1.ment_div IN ( c_mente_kbn_add )
  ;
  v_update_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■手配かんばん設定枚数マスタ[C_S102D]  (連携開始)更新件数：' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0312').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_topics_link_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイル作成処理
  概要   : かんばん設定枚数マスタから、TOPICS連携ファイルを作成する。
  名前   : pr_create_topics_link_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_create_topics_link_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- 変数
  v_file_name            VARCHAR2(256) := NULL;    -- TOPICS連携ファイル名
  v_is_true              BOOLEAN       := NULL;
  v_format_tbl           C_S9911Q.tbl_text_rec_type;
  
  -- テキストファイル
  v_lt_text              C_S9910Q.array_bufer_type := C_S9910Q.array_bufer_type();
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_create_topics_link_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- コレクションの初期化
  v_format_tbl.DELETE;
  
  -- テキストファイルのフォーマット取得
  v_format_tbl := C_S9911Q.fn_get_txtfile_format(g_const_char('c_topics_file_maisu').val);
  
  -- TOPICS連携ファイルを作成
  -- ①ファイル存在チェック時に取得した「cur_topics_link」(TOPICS連携対象の送信ファイルフォルダ一覧)を使用
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    
    -- フォーマットの件数分、コレクションを作成
    v_lt_text.DELETE;
    v_lt_text.extend(v_format_tbl.COUNT);
    
    -- ②TOPICS連携対象データを行単位で取得
    FOR rec IN cur_output_data( g_tbl_topics_link_result(i).topics_mas_loc)
    LOOP
      
      -- ③取得した項目を設定(数値、日付型は文字列に変換する）
      v_lt_text(1)  := NULL;
      v_lt_text(2)  := rec.vendor;                             -- 仕入先
      v_lt_text(3)  := rec.factory_div;                        -- 仕入先工区
      v_lt_text(4)  := rec.recv;                               -- 受入
      v_lt_text(5)  := rec.ship_loc;                           -- 出荷場
      v_lt_text(6)  := rec.delv;                               -- 納入先
      v_lt_text(7)  := rec.delv_factory_div;                   -- 納入先工区
      v_lt_text(8)  := rec.unif_num;                           -- 背番号
      v_lt_text(9)  := CASE WHEN rec.cust_supplied = c_yes_flg THEN                  -- 品番
                         -- 支給品
                         CASE WHEN NVL(rec.ruibetsu,c_null_string) = c_null_string
                           THEN   rec.item
                           ELSE   rec.item || c_item_rev_connect || rec.ruibetsu
                         END
                       ELSE
                         -- 支給品以外(自給品）
                         CASE WHEN NVL(rec.revision,c_null_string) = c_null_string
                           THEN   rec.item
                           ELSE   rec.item  || rec.revision
                         END
                       END;
      v_lt_text(10) := TO_CHAR(rec.acm_qty);               -- 収容数
      
      v_lt_text(11) := NULL;
      v_lt_text(12) := NULL;
      v_lt_text(13) := NULL;
      v_lt_text(14) := NULL;
      v_lt_text(15) := NULL;
      v_lt_text(16) := NULL;
      v_lt_text(17) := NULL;
      v_lt_text(18) := TO_CHAR(rec.effbeg_date, g_const_char('c_topics_date_shortformat').val);           -- 次回計画日
      v_lt_text(19) := TO_CHAR(rec.kanban_qty);             -- 次回設定枚数
      v_lt_text(20) := TO_CHAR(rec.product_qty);            -- 次回設定数量
      
      v_lt_text(21) := NULL;
      
      -- ④固定長変換処理
      FOR j IN 1 .. v_lt_text.COUNT
      LOOP
        -- 雛形の桁数に揃える(空白は雛形に設定した文字で埋める）
        v_lt_text(j) := C_S9910Q.fn_text_to_format(   v_lt_text(j)                -- 対象文字列
                                                    , v_format_tbl(j).len         -- 桁数
                                                    , v_format_tbl(j).dummy       -- 桁数が足りない場合は、指定した文字を挿入
                                                  );
      END LOOP;
      
      -- ⑤テキストファイル出力
      C_S9910Q.pr_output_text_file(   g_tbl_topics_link_result(i).send_dir           -- ディレクトリ
                                    , g_tbl_topics_link_result(i).file_name          -- ファイル名
                                    , v_lt_text                                      -- ファイル出力する1レコード分のテキストデータ
                                    , g_const_char('c_separator_char').val           -- 囲い文字
                                    , g_const_char('c_break_char').val               -- 区切り文字
                                    , p_out_message_cd        -- メッセージコード
                                    , p_out_result            -- 処理結果コード
                                  );
                   
      IF p_out_result  = g_const_char('c_result_error').val THEN
         pr_del_topics_file;
         p_out_message_cd := g_msg_id('c_msg_id_E0300').val;
         p_out_result     := g_const_char('c_result_error').val;
         RETURN;
      END IF;

      -- ⑥出力結果確認
      v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
      IF NOT v_is_true THEN
        RETURN;
      END IF;
    END LOOP;
  END LOOP;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_create_topics_link_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS送信バッチ起動
  概要   : TOPICS送信バッチを起動する。
  名前   : pr_call_send_topics_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_call_send_topics_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_is_true   BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_call_send_topics_file' , g_exe_timestamp );
  p_out_exe_flg := FALSE;
  
  g_buffer := '**  TOPICS送信(共通)[C_S0303Q]を呼出  **';
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- TOPICS送信(共通)を実行  
  C_S0303Q.pr_main(   p_ccn                                          -- 会社コード
                    , g_exe_user_id                                  -- ユーザID
                    , g_const_char('c_topics_file_maisu').val        -- 送信ファイルID
                    , c_topics_null_string                           -- TOPICS指定の空白値
                    , p_out_message_cd     -- OUT メッセージコード
                    , p_out_result         -- OUT 処理結果コード
                  );
  
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN
    -- 連携ファイルを削除する
    pr_del_topics_file;
    RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_send_topics_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携終了処理
  概要   : TOPICS連携終了処理をする。
  名前   : pr_topics_link_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_topics_link_end(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count1 NUMBER(5) := 0;                              -- かんばん設定枚数(適用終了日更新)更新件数
  v_update_count2 NUMBER(5) := 0;                              -- かんばん計算結果更新件数
  v_update_count3 NUMBER(5) := 0;                              -- かんばん設定枚数(TOPICS日更新)更新件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_topics_link_end', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    FOR rec IN cur_output_data( g_tbl_topics_link_result(i).topics_mas_loc) 
    LOOP
       -- ■手配かんばん設定枚数マスタ（適用終了日)の更新
       BEGIN
         UPDATE  c_s102d  mst1
            SET  mst1.effend_date    =  rec.effbeg_date - 1                            -- 適用終了日
               , mst1.lock_date      =  TRUNC(SYSDATE)                                 -- タイムスタンプ日付
               , mst1.lock_time      =  TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
               , mst1.update_dtm     =  TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
               , mst1.update_program =  c_program_name                                 -- データ更新元プログラム
               , mst1.update_id      =  g_exe_user_id                                  -- データ更新元リソース
          WHERE  mst1.ccn            =  rec.ccn                       -- 会社コード
            AND  mst1.vendor         =  rec.vendor                    -- 仕入先コード
            AND  mst1.ven_loc        =  rec.ven_loc                   -- 仕入先LOC
            AND  mst1.factory_div    =  rec.factory_div               -- 仕入先工区
            AND  mst1.recv           =  rec.recv                      -- 受入
            AND  mst1.ship_loc       =  rec.ship_loc                  -- 出荷場
            AND  mst1.item           =  rec.item                      -- 品目
            AND  mst1.revision       =  rec.revision                  -- 版数
            AND  mst1.link_date      IS NOT  NULL                     -- TOPICS連携日
            AND  mst1.effend_date    =  c_max_date                    -- 適用開始日
         ;
       EXCEPTION
        WHEN OTHERS THEN
          pr_del_topics_file;
          p_out_message_cd := g_msg_id('c_msg_id_E0312').val;
          p_out_result     := g_const_char('c_result_error').val;
          RETURN;
       END;
       v_update_count1 := v_update_count1 + 1;
       
       -- ■かんばん設定枚数計算結果マスタの更新
       BEGIN
         UPDATE  c_s202d  mst2
           SET  mst2.link_date      =  g_peve_date                                    -- TOPICS連携日
              , mst2.lock_date      =  TRUNC(SYSDATE)                                 -- タイムスタンプ日付
              , mst2.lock_time      =  TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
              , mst2.update_dtm     =  TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
              , mst2.update_program =  c_program_name                                 -- データ更新元プログラム
              , mst2.update_id      =  g_exe_user_id                                  -- データ更新元リソース
         WHERE
                mst2.ccn            =  rec.ccn           -- 会社コード
           AND  mst2.vendor         =  rec.vendor        -- 仕入先コード
           AND  mst2.ven_loc        =  rec.ven_loc       -- 仕入先LOC
           AND  mst2.factory_div    =  rec.factory_div   -- 仕入先工区
           AND  mst2.recv           =  rec.recv          -- 受入
           AND  mst2.ship_loc       =  rec.ship_loc      -- 出荷場
           AND  mst2.item           =  rec.item          -- 品目
           AND  mst2.revision       =  rec.revision      -- 版数
           AND  mst2.link_date      IS NULL              -- TOPICS連携日
           AND  mst2.start_date     <= rec.effbeg_date   -- 適用開始日
         ;
        EXCEPTION
          WHEN OTHERS THEN
            pr_del_topics_file;
            p_out_message_cd := g_msg_id('c_msg_id_E0295').val;
            p_out_result     := g_const_char('c_result_error').val;
            RETURN;
        END;
        v_update_count2 := v_update_count2 + 1;
       
    END LOOP;
  END LOOP;
  
  -- ■手配かんばん設定枚数マスタ(TOPICS連携日)の更新
  UPDATE c_s102d mst3
     SET  mst3.ment_div       = c_mente_kbn_none                            -- メンテナンス区分
        , mst3.link_date      = g_peve_date                                 -- 業務日付
        , mst3.lock_date      = TRUNC(SYSDATE)                              -- タイムスタンプ日付
        , mst3.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
        , mst3.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
        , mst3.update_program = c_program_name                              -- データ更新元プログラム
        , mst3.update_id      = g_exe_user_id                               -- データ更新元リソース
  WHERE mst3.ment_div IN (c_mente_kbn_bat_add)
  ;
  v_update_count3 := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数マスタ[C_S102D](適用終了日)更新件数：' || TO_CHAR(v_update_count1);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数計算結果マスタ[C_S202D]更新件数：' || TO_CHAR(v_update_count2);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  -- 処理件数を出力
  g_buffer := '  ■かんばん設定枚数マスタ[C_S102D](TOPICS連携日)更新件数：' || TO_CHAR(v_update_count3);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  pr_del_topics_file;
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    pr_del_topics_file;
    p_out_message_cd := g_msg_id('c_msg_id_E0312').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_topics_link_end;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイルを削除する
  概要   : 作成中のTOPICS連携ファイルを削除する
  名前   : pr_del_topics_file
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_del_topics_file
IS
BEGIN
  
  g_buffer := '  ■連携ファイル削除件数：' || TO_CHAR(g_tbl_topics_link_result.COUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);

  -- 全工場のフォルダから連携ファイルを削除する
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    -- かんばん設定枚数マスタ登録
    C_S9910Q.pr_del_text_file(g_tbl_topics_link_result(i).send_dir, g_tbl_topics_link_result(i).file_name );
  END LOOP;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_del_topics_file;


END C_S0504Q;
/

show error

