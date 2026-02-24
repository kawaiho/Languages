CREATE OR REPLACE PACKAGE GLOVIA.C_F1132Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 仕入先マスタチェックバッチ
  概要   : 仕入先変換マスタの作成、仕入先アンマッチリストの出力
  名前   : C_F1132Q
  履歴   :
    2014-02-17  FW)ASANO  新規作成  V1.000
    2014-03-03  FW)AKISADA 変更     V1.001
           クライアント側でSPOOLしてファイルを作成する仕様に変更されたため
           DBMS_OUTPUTで、SQLPlusのプロンプトに出力できるように修正
    2014-09-16  FW)AKISADA  変更    V1.003
           ME-013対応 対象データ取得条件誤り修正
    2017-05-24  FJ)Shige  変更      V1.004
           会計側取引先が5桁の場合も、ユーザ開放域に値が設定されている場合は
           その値を有効とする。
*******************************************************************************/

  -- 仕入先マスタチェック処理
  FUNCTION fn_f1132q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_out_flag          IN  VARCHAR2
    , p_year_month        IN  VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1132Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1132Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1132Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- 業務年月取得
  c_messageid_E0210         CONSTANT VARCHAR2(5) := 'E0210';
  c_message_E0210           CONSTANT VARCHAR2(100) := '業務年月の取得でエラーが発生しました。';

  -- 仕入先変換マスタ作成
  c_messageid_E0198         CONSTANT VARCHAR2(5) := 'E0198';
  c_message_E0198           CONSTANT VARCHAR2(100) := '仕入先変換マスタ[C_W102D]の登録でエラーが発生しました。';

  -- 区分明細マスタ取得
  c_messageid_E0227         CONSTANT VARCHAR2(5) := 'E0227';
  c_message_E0227           CONSTANT VARCHAR2(100) := '区分明細マスタ[C_A120D]が登録されていません。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

  c_out_flag_prom           CONSTANT VARCHAR2(1) := '0';      -- プロンプト出力
  c_out_flag_file           CONSTANT VARCHAR2(1) := '1';      -- ORACLEファイル出力
  c_out_flag_dual           CONSTANT VARCHAR2(1) := '2';      -- 両方出力

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- [会計取引先取込ワーク] を検索するカーソル
  CURSOR cur_vendor_wk(
    x_year_month  VARCHAR2
  )
  IS
    SELECT
      vendor ,             -- 取引先コード
      vendor_short_name ,  -- 取引先短名称
      effect_to_date ,     -- 有効終了日付
      user_free            -- ユーザ開放域
    FROM
      (SELECT
        vendor ,             -- 取引先コード
        vendor_short_name ,  -- 取引先短名称
        effect_to_date ,     -- 有効終了日付
        user_free ,          -- ユーザ開放域
        ROW_NUMBER()
          OVER (PARTITION BY vendor ORDER BY vendor, effect_to_date DESC) rownumber
      FROM c_w301d
      WHERE
        gl_ccn  =  'E0'                                                 -- 会社コード
        AND ((user_free  !=  ' ' AND user_free IS NOT NULL)             -- ユーザ開放域あり
        OR    LENGTH(vendor) = 5)                                       -- 取引先コード５桁
        AND (   effect_to_date   >= x_year_month || '01'
            AND effect_from_date <= TO_CHAR( SYSDATE, 'YYYYMMDD' ) )     -- 有効年月
      ORDER BY vendor)
    WHERE
      rownumber = 1  --有効終了日付が最大のレコードのみを取得
    ORDER BY vendor
  ;

  -- [仕入先アンマッチリスト] の出力対象を検索するカーソル
  CURSOR cur_unmuch_list
  IS
    SELECT
      AA.ap_vendor AS a_ap_vendor,
      AA.vendor AS a_vendor,
      AA.ap_vendor_name AS a_ap_vendor_name,
      BB.vendor AS b_vendor,
      BB.name AS b_name
    FROM ( SELECT ap_vendor
                , vendor
                , ap_vendor_name
             FROM c_w102d
            WHERE vendor IN ( SELECT vendor
                                FROM c_a107d
                               WHERE cust_supplied = ' '
                            )
         ) AA
         FULL OUTER JOIN ( SELECT CC.vendor
                                , CC.name
                             FROM ven_loc CC
                                  INNER JOIN c_a107d DD
                                          ON CC.vendor        = DD.vendor
                                         AND CC.ven_loc       = DD.ven_loc
                                         AND DD.cust_supplied = ' '
                            WHERE CC.deleted = ' '
                              AND (  CC.ven_loc = ' '
                                  OR CC.ven_loc IS NULL )
                         ) BB
                 ON AA.vendor = BB.vendor
    WHERE (  AA.vendor IS NULL
          OR BB.vendor IS NULL)
    ORDER BY
          AA.vendor,BB.vendor
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_a120d_dir       c_a120d%ROWTYPE;          -- 区分明細マスタ（出力ディレクトリ名）
  g_a120d_file      c_a120d%ROWTYPE;          -- 区分明細マスタ（出力ファイル名）

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    , p_year_month  IN  VARCHAR2
    , p_out_flag    IN  VARCHAR2
    ) RETURN NUMBER;

  -- [会計取引先取込ワーク]を読み込み、[仕入先変換マスタ]を出力
  PROCEDURE pr_vendor_change_upd(
      p_year_month  IN  VARCHAR2
    );

  -- [仕入先変換マスタ]とPEVE MaCS[仕入先マスタ]の整合性チェックを行い、
  -- [仕入先アンマッチリスト]のCSVを出力
  PROCEDURE pr_vendor_errlist_out(
      p_ccn         IN  VARCHAR2
    , p_out_flag    IN  VARCHAR2
    );

  -- [区分明細マスタ]から出力ディレクトリ名と出力ファイル名を取得
  PROCEDURE pr_get_a120d(
      p_ccn         IN  VARCHAR2
    );

  -- [会計取引先取込ワーク]ユーザ開放域の仕入先コードを配列に展開
  PROCEDURE pr_csv_to_table(
      p_csv         IN  VARCHAR2
    , p_csv_count   OUT PLS_INTEGER
    , p_csv_table   OUT DBMS_UTILITY.MAXNAME_ARRAY
    );

/*******************************************************************************
  タイプ : ファンクション
  機能   : 仕入先マスタチェック処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_f1132q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_out_flag         : IN  ファイル出力先(0:プロンプト/1:ファイル/2:両方)
    p_year_month       : IN  処理対象年月 (YYYYMM) デフォルトNULL
*******************************************************************************/
FUNCTION fn_f1132q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  , p_out_flag          IN  VARCHAR2
  , p_year_month        IN  VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_peve_date         DATE;                     -- peve業務日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1132q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || '],'
              || 'ファイル出力先[' || p_out_flag || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn , p_year_month , p_out_flag );

  IF v_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_f1132q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して仕入先変換マスタを作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_year_month : IN  処理対象年月 (YYYYMM)
    p_out_flag   : IN  ファイル出力先
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  , p_year_month  IN  VARCHAR2
  , p_out_flag    IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 処理年月を設定
  IF p_year_month IS NULL THEN
    -- システム日付の前月
    v_year_month := TO_CHAR(ADD_MONTHS(SYSDATE, -1), 'YYYYMM');
  ELSE
    -- 処理年月を設定
    v_year_month := p_year_month;
  END IF;

  -- [会計取引先取込ワーク]を読み込み、[仕入先変換マスタ]を出力
  pr_vendor_change_upd(v_year_month);

  -- [仕入先変換マスタ]とPEVE MaCS[仕入先マスタ]の整合性チェックを行い、
  -- [仕入先アンマッチリスト]のCSVを出力
  pr_vendor_errlist_out(p_ccn, p_out_flag);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕入先変換マスタ作成
  概要   : 仕入先変換マスタを作成する
  名前   : pr_vendor_change_upd
--------------------------------------------------------------------------------
  パラメタ一覧
    p_year_month : IN  処理対象年月
*******************************************************************************/
PROCEDURE pr_vendor_change_upd(
    p_year_month  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
  v_ins_count           NUMBER := 0;                  -- 出力件数
  csv_count             PLS_INTEGER;                  -- CSVカウント
  csv_table             DBMS_UTILITY.MAXNAME_ARRAY;   -- CSVテーブル
  i                     NUMBER;
  v_vendor              VARCHAR2(10) := '';
  v_vendor_short_name   VARCHAR2(16) := '';
  v_user_free           VARCHAR2(64) := '';
  x_year_month          VARCHAR2(6);
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_vendor_change_upd';

  x_year_month := p_year_month;

  -- 仕入先変換マスタを削除する(全件削除)
  DELETE FROM c_w102d;

  -- 会計取引先取込ワークを検索する
  FOR rec IN cur_vendor_wk(
      x_year_month
  )
  LOOP

    -- ログ出力用
    v_vendor := rec.vendor;
    v_vendor_short_name := rec.vendor_short_name;
    v_user_free := rec.user_free;

--2017/05/24 MOD-S by FJ)Shige
--    -- 取引先コードが5桁の時
--    IF LENGTH(rec.vendor) = 5 THEN
    -- 取引先コードが5桁で、かつ、ユーザ開放域に仕入先コードが未設定の時
    IF LENGTH(rec.vendor) = 5 AND RTRIM(rec.user_free) IS NULL THEN
--2017/05/24 MOD-E

      -- [仕入先変換マスタ] に１レコード追加
      -- 5桁の時は取引先コードを仕入先コードに設定する
      INSERT INTO c_w102d
        ( ap_vendor                           -- 会計取引先コード
        , vendor                              -- 仕入先コード
        , ap_vendor_name                      -- 会計取引先短名称
        , user_alpha1                         -- ユーザ英字１
        , user_alpha2                         -- ユーザ英字２
        , user_alpha3                         -- ユーザ英字３
        , user_num1                           -- ユーザ数字１
        , user_num2                           -- ユーザ数字２
        , user_num3                           -- ユーザ数字３
        , user_date                           -- ユーザ日付
        , user_time                           -- ユーザ時間
        , lock_date                           -- タイムスタンプ日付
        , lock_time                           -- タイムスタンプ時刻
        , insert_dtm                          -- データ登録日時
        , insert_program                      -- データ登録元プログラム
        , insert_id                           -- データ登録元リソース
        , update_dtm                          -- データ更新日時
        , update_program                      -- データ更新元プログラム
        , update_id                           -- データ更新元リソース
        )
      VALUES
        ( rec.vendor                                  -- 取引先コード
        , rec.vendor                                  -- 取引先コードを仕入先コードとする
        , rec.vendor_short_name                       -- 取引先短名称
        , ' '                                         -- ユーザ英字１
        , ' '                                         -- ユーザ英字２
        , ' '                                         -- ユーザ英字３
        , 0                                           -- ユーザ数字１
        , 0                                           -- ユーザ数字２
        , 0                                           -- ユーザ数字３
        , NULL                                        -- ユーザ日付
        , ' '                                         -- ユーザ時間
        , TRUNC( SYSDATE )                            -- タイムスタンプ日付
        , TO_CHAR( SYSDATE, 'HH24MISS' )              -- タイムスタンプ時刻
        , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
        , 'C_F1132Q'                                  -- データ登録元プログラム
        , 'BAT'                                       -- データ登録元リソース
        , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
        , 'C_F1132Q'                                  -- データ更新元プログラム
        , 'BAT'                                       -- データ更新元リソース
        );

      -- 出力件数
      v_ins_count := v_ins_count + 1;

    ELSE

      -- 上記以外の時はユーザ開放域に仕入先コードが設定されている時のみ処理対象
      -- ユーザ開放域をバラして仕入先コードに設定しその個数だけ出力する
      IF rec.user_free != ' ' AND rec.user_free IS NOT NULL THEN

        pr_csv_to_table(rec.user_free , csv_count , csv_table);

        i := 1;

        WHILE i < csv_count + 1 LOOP

          -- [仕入先変換マスタ] に１レコード追加
          INSERT INTO c_w102d
            ( ap_vendor                           -- 会計取引先コード
            , vendor                              -- 仕入先コード
            , ap_vendor_name                      -- 会計取引先短名称
            , user_alpha1                         -- ユーザ英字１
            , user_alpha2                         -- ユーザ英字２
            , user_alpha3                         -- ユーザ英字３
            , user_num1                           -- ユーザ数字１
            , user_num2                           -- ユーザ数字２
            , user_num3                           -- ユーザ数字３
            , user_date                           -- ユーザ日付
            , user_time                           -- ユーザ時間
            , lock_date                           -- タイムスタンプ日付
            , lock_time                           -- タイムスタンプ時刻
            , insert_dtm                          -- データ登録日時
            , insert_program                      -- データ登録元プログラム
            , insert_id                           -- データ登録元リソース
            , update_dtm                          -- データ更新日時
            , update_program                      -- データ更新元プログラム
            , update_id                           -- データ更新元リソース
            )
          VALUES
            ( rec.vendor                                  -- 取引先コード
            , TO_SINGLE_BYTE(csv_table(i))                -- ユーザ開放域をバラした状態
            , rec.vendor_short_name                       -- 取引先短名称
            , ' '                                         -- ユーザ英字１
            , ' '                                         -- ユーザ英字２
            , ' '                                         -- ユーザ英字３
            , 0                                           -- ユーザ数字１
            , 0                                           -- ユーザ数字２
            , 0                                           -- ユーザ数字３
            , NULL                                        -- ユーザ日付
            , ' '                                         -- ユーザ時間
            , TRUNC( SYSDATE )                            -- タイムスタンプ日付
            , TO_CHAR( SYSDATE, 'HH24MISS' )              -- タイムスタンプ時刻
            , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
            , 'C_F1132Q'                                  -- データ登録元プログラム
            , 'BAT'                                       -- データ登録元リソース
            , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
            , 'C_F1132Q'                                  -- データ更新元プログラム
            , 'BAT'                                       -- データ更新元リソース
            );

          -- 出力件数
          v_ins_count := v_ins_count + 1;

          i := i + 1;

        END LOOP;

      END IF;

    END IF;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '仕入先変換マスタ 出力件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 仕入先変換マスタ登録エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0198, c_message_E0198);
    g_buffer := '取引先コード：' || v_vendor;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '取引先短名称：' || v_vendor_short_name;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'ユーザ開放域：' || v_user_free;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_vendor_change_upd;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕入先アンマッチリスト出力
  概要   : 仕入先アンマッチリストを出力する
  名前   : pr_vendor_errlist_out
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_out_flag   : IN  ファイル出力先
*******************************************************************************/
PROCEDURE pr_vendor_errlist_out(
    p_ccn           IN  VARCHAR2
  , p_out_flag      IN  VARCHAR2
  )
IS
  v_filedir           VARCHAR2(256) := NULL;    -- 出力先ディレクトリ名
  v_filename          VARCHAR2(256) := NULL;    -- 出力ファイル名
  v_file              utl_file.file_type;
  v_open_flag         BOOLEAN := FALSE;
  v_buffer            VARCHAR2(1024);
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_out_count         NUMBER(10) := 0;          -- 出力件数
  cnt                 NUMBER(10) := 0;          -- アンマッチ件数
  v_err               VARCHAR2(50) := '';       -- エラーメッセージ領域
  v_err1              VARCHAR2(50) := 'PEVE-Macs側の仕入先未登録エラー';
  v_err2              VARCHAR2(50) := '会計側の取引先マスタ未登録エラー';
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_vendor_errlist_out';

  SELECT COUNT(*) INTO cnt
    FROM c_w102d AA FULL OUTER JOIN ven_loc BB
    ON (AA.vendor = BB.vendor)
  WHERE (BB.ven_loc = ' ' OR BB.ven_loc IS NULL)
    AND (AA.vendor IS NULL
    OR   BB.vendor IS NULL);

  IF cnt > 0 THEN

    -- ファイル出力時
    IF p_out_flag <> c_out_flag_prom THEN

      -- ファイル出力先ディレクトリ名とファイル名を取得
      pr_get_a120d(p_ccn);

      v_filedir := g_a120d_dir.free_alpha9;      -- 区分明細マスタより取得する
      v_filename := g_a120d_file.free_alpha9;    -- 区分明細マスタより取得する

      -- ファイルを上書きモードで開く
      v_file := UTL_FILE.FOPEN( v_filedir, v_filename, 'W' );
      v_open_flag := TRUE;

    END IF;

    -- 仕入先アンマッチリスト 出力
    -- ファイル出力
    IF p_out_flag <> c_out_flag_prom THEN
      -- 発行日
      v_buffer := '仕入先アンマッチリスト  発行日時：' || TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');
      UTL_FILE.PUTF( v_file,  v_buffer || '\n' );
      -- 改行
      UTL_FILE.PUTF( v_file,'\n' );
      -- 見出し
      v_buffer := '会計取引先コード,購買仕入先コード,取引先名,仕入先コード,仕入先名,エラーメッセージ';
      UTL_FILE.PUTF( v_file,  v_buffer || '\n' );
    END IF;
    -- プロンプト出力
    IF p_out_flag <> c_out_flag_file THEN
      -- 発行日
      v_buffer := '仕入先アンマッチリスト  発行日時：' || TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');
      DBMS_OUTPUT.PUT_LINE( v_buffer );
      -- 改行
      DBMS_OUTPUT.PUT_LINE( ' ' );
      -- 見出し
      v_buffer := '会計取引先コード,購買仕入先コード,取引先名,仕入先コード,仕入先名,エラーメッセージ';
      DBMS_OUTPUT.PUT_LINE( v_buffer );
    END IF;

    -- 仕入先変換マスタと仕入先マスタを比較
    FOR rec IN cur_unmuch_list
    LOOP

      -- エラーメッセージを設定
      IF rec.b_vendor IS NULL AND rec.a_vendor IS NOT NULL THEN

        -- PEVE-Macs側の仕入先未登録エラー
        v_err := v_err1;

        -- 明細
        v_buffer := rec.a_ap_vendor || ',' || rec.a_vendor || ',' || rec.a_ap_vendor_name || ',' || rec.b_vendor || ',' || rec.b_name || ',' || v_err;

        -- ファイル出力
        IF p_out_flag <> c_out_flag_prom THEN
          UTL_FILE.PUTF( v_file,  v_buffer || '\n' );
        END IF;
        -- プロンプト出力
        IF p_out_flag <> c_out_flag_file THEN
          DBMS_OUTPUT.PUT_LINE( v_buffer );
        END IF;

        v_out_count := v_out_count + 1;

      ELSIF rec.a_vendor IS NULL AND rec.b_vendor IS NOT NULL THEN

        -- 会計側の取引先マスタ未登録エラー
        v_err := v_err2;

        -- 明細
        v_buffer := rec.a_ap_vendor || ',' || rec.a_vendor || ',' || rec.a_ap_vendor_name || ',' || rec.b_vendor || ',' || rec.b_name || ',' || v_err;
        -- ファイル出力
        IF p_out_flag <> c_out_flag_prom THEN
          UTL_FILE.PUTF( v_file,  v_buffer || '\n' );
        END IF;
        -- プロンプト出力
        IF p_out_flag <> c_out_flag_file THEN
          DBMS_OUTPUT.PUT_LINE( v_buffer );
        END IF;

        v_out_count := v_out_count + 1;

      END IF;

    END LOOP;

    -- ファイルを閉じる
    IF p_out_flag <> c_out_flag_prom THEN
      UTL_FILE.FCLOSE( v_file );
      v_open_flag := FALSE;
    END IF;

  END IF;

  -- 処理結果ログ出力
  g_buffer := '仕入先アンマッチリスト 出力件数：' || TO_CHAR( v_out_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- ファイルを閉じる
    IF v_open_flag = TRUE THEN
      UTL_FILE.FCLOSE( v_file );
    END IF;

    RAISE;

END pr_vendor_errlist_out;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : ファイル出力先取得
  概要   : 区分明細マスタを検索してディレクトリ名とファイル名を取得する
  名前   : pr_get_a120d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn       : IN  会社コード
*******************************************************************************/
PROCEDURE pr_get_a120d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_code_div1           VARCHAR2(8) := 'W03001';  -- 区分明細マスタ検索キー
  v_code_div2           VARCHAR2(8) := 'W03002';  -- 区分明細マスタ検索キー
  v_code_div_dtl        VARCHAR2(8) := '001';     -- 区分明細マスタ検索キー
  v_code_key            VARCHAR2(8);
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_a120d';


  -- 区分明細マスタを検索（出力先ディレクトリ名）
  v_code_key := v_code_div1;
  SELECT * INTO g_a120d_dir
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_code_key
     AND div_dtl_no = v_code_div_dtl
  ;

  -- 区分明細マスタを検索（出力先ファイル名）
  v_code_key := v_code_div2;
  SELECT * INTO g_a120d_file
    FROM c_a120d
   WHERE ccn        = p_ccn
     AND div_no     = v_code_key
     AND div_dtl_no = v_code_div_dtl
  ;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 区分明細マスタ検索エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0227, c_message_E0227);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分コード：' || v_code_key;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '区分明細コード：' || v_code_div_dtl;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_get_a120d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 仕入先コード分割
  概要   : ユーザ開放域の仕入先コードを配列に格納する
  名前   : pr_csv_to_table
--------------------------------------------------------------------------------
  パラメタ一覧
    p_csv               : IN  CSV文字列
    p_csv_count         : OUT CSVカウント
    p_csv_table         : OUT CSVテーブル
*******************************************************************************/
PROCEDURE pr_csv_to_table(
    p_csv               IN  VARCHAR2,                       -- CSV文字列
    p_csv_count         OUT PLS_INTEGER,                    -- CSVカウント
    p_csv_table         OUT DBMS_UTILITY.MAXNAME_ARRAY      -- CSVテーブル
)
IS
    separator           CHAR(1) := '/';                     -- セパレータ
    curpos              PLS_INTEGER := 1;                   -- 現在位置
    endpos              PLS_INTEGER := LENGTH(p_csv);       -- 終端位置
    seppos              PLS_INTEGER;                        -- セパレータ位置
    quot1pos            PLS_INTEGER;                        -- 引用符位置1
    quot2pos            PLS_INTEGER;                        -- 引用符位置2
    tmp_csv_table       DBMS_UTILITY.MAXNAME_ARRAY;         -- CSVテーブル(temp)
BEGIN

    p_csv_count := 0;

    -- セパレータを探す
    seppos := INSTR( p_csv, separator, curpos, 1 );

    -- セパレータが１つも存在しない時
    IF seppos = 0 THEN

      p_csv_count := 1;
      tmp_csv_table( p_csv_count ) := SUBSTR( p_csv, curpos, endpos );

    ELSE

      -- 終端位置に達するまで繰り返す
      WHILE curpos < endpos LOOP

        -- セパレータを探す
        seppos := INSTR( p_csv, separator, curpos, 1 );

        -- それ以上セパレータが見つからない時
        IF seppos = 0 THEN

          -- テーブルに値をセットする
          p_csv_count := p_csv_count + 1;
          tmp_csv_table( p_csv_count ) := SUBSTR( p_csv, curpos, endpos );
          curpos := endpos;

        ELSE

          -- テーブルに値をセットする
          p_csv_count := p_csv_count + 1;
          tmp_csv_table( p_csv_count ) := SUBSTR( p_csv, curpos, seppos - curpos );
          curpos := seppos + 1;

        END IF;

      END LOOP;

    END IF;

    p_csv_table := tmp_csv_table;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    RAISE;

END pr_csv_to_table;

END C_F1132Q;
/
