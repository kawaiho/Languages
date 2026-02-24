CREATE OR REPLACE PACKAGE GLOVIA.C_F1133Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 仕入先マスタチェックバッチ
  概要   : 仕入先変換マスタの作成、仕入先アンマッチリストの出力(有効開始/終了日付）
  名前   : C_F1133Q
  履歴   :
    2015-08-18  FW)kawasaki  新規作成  V1.000
    2017-05-24  FJ)Shige     変更      V1.001
           会計側取引先が5桁の場合も、ユーザ開放域に値が設定されている場合は
           その値を有効とする。
*******************************************************************************/

  -- 仕入先マスタチェック処理
  FUNCTION fn_F1133Q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_F1133Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1133Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_F1133Q';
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
  c_message_E0198           CONSTANT VARCHAR2(100) := '仕入先変換マスタ[C_W103D]の登録でエラーが発生しました。';

  -- 区分明細マスタ取得
  c_messageid_E0227         CONSTANT VARCHAR2(5) := 'E0227';
  c_message_E0227           CONSTANT VARCHAR2(100) := '区分明細マスタ[C_A120D]が登録されていません。';

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了


  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- [会計取引先取込ワーク] を検索するカーソル
  CURSOR cur_vendor_wk
  IS
    SELECT
      vendor              -- 取引先コード
     ,vendor_short_name   -- 取引先短名称
     ,effect_from_date    -- 有効開始日付
     ,effect_to_date      -- 有効終了日付
     ,user_free           -- ユーザ開放域
    FROM c_w301d
    WHERE  
      gl_ccn  =  'E0'                                                 -- 会社コード
      AND (  (       user_free  !=  ' '
                 AND user_free IS NOT NULL                            -- ユーザ開放域あり
             ) 
             OR 
             LENGTH(vendor) = 5                                       -- 取引先コード５桁
           )       
    ORDER BY vendor 

  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);           -- 作業領域

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------

  -- 主処理
  FUNCTION fn_main(
      p_ccn         IN  VARCHAR2
    ) RETURN NUMBER;

  -- [会計取引先取込ワーク]を読み込み、[仕入先変換マスタ]を出力
  PROCEDURE pr_vendor_change_upd;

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
  名前   : fn_F1133Q_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_f1133q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_peve_date         DATE;                     -- peve業務日付

BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_f1133q_main';

  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  c_x9141q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']' ;
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_ccn );

  IF v_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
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
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_f1133q_main;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 業務年月を取得して仕入先変換マスタを作成する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: c_ret_code_ok 異常時: c_ret_code_error）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_main(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';


  -- [会計取引先取込ワーク]を読み込み、[仕入先変換マスタ]を出力
  pr_vendor_change_upd;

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
*******************************************************************************/
PROCEDURE pr_vendor_change_upd
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
  v_ins_count           NUMBER := 0;                  -- 出力件数
  csv_count             PLS_INTEGER;                  -- CSVカウント
  csv_table             DBMS_UTILITY.MAXNAME_ARRAY;   -- CSVテーブル
  i                     NUMBER;
  v_vendor              VARCHAR2(10) := '';
  v_vendor_short_name   VARCHAR2(16) := '';
  v_user_free           VARCHAR2(64) := '';
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_vendor_change_upd';

  -- 仕入先変換マスタを削除する(全件削除)
  DELETE FROM c_w103d;

  -- 会計取引先取込ワークを検索する
  FOR rec IN cur_vendor_wk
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
      INSERT INTO c_w103d
        ( effect_from_date                    -- 有効開始日
        , effect_to_date                      -- 有効終了日
        , ap_vendor                           -- 会計取引先コード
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
        ( rec.effect_from_date                        -- 有効開始日
        , rec.effect_to_date       	                  -- 有効日終了日
        , rec.vendor                                  -- 取引先コード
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
        , 'C_F1133Q'                                  -- データ登録元プログラム
        , 'BAT'                                       -- データ登録元リソース
        , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
        , 'C_F1133Q'                                  -- データ更新元プログラム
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
          INSERT INTO c_w103d
            ( effect_from_date                    -- 有効開始日
            , effect_to_date       	              -- 有効日終了日
            , ap_vendor                           -- 会計取引先コード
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
            ( rec.effect_from_date                        -- 有効開始日
            , rec.effect_to_date       	                  -- 有効日終了日
            , rec.vendor                                  -- 取引先コード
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
            , 'C_F1133Q'                                  -- データ登録元プログラム
            , 'BAT'                                       -- データ登録元リソース
            , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
            , 'C_F1133Q'                                  -- データ更新元プログラム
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

END C_F1133Q;
/
