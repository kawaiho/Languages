CREATE OR REPLACE PACKAGE C_S9902Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 共通定数定義(新調達)
  概要   : 新調達で使用する共通の定数を定義する。
  名前   : C_S9902Q
  履歴   :
    2017-10-13  FJ)K.YONEYAMA          新規作成  V1.000
*******************************************************************************/
  
  --------------------------------------
  -- 共通定義
  --------------------------------------
  TYPE rec_const_char IS RECORD (val VARCHAR2(30));  -- 文字型
  TYPE rec_const_num  IS RECORD (val NUMBER(12,4));  -- 数字型
  
  -- 定数格納用テーブル
  TYPE tbl_const_char IS TABLE OF rec_const_char INDEX BY VARCHAR2(30);
  TYPE tbl_const_num  IS TABLE OF rec_const_num  INDEX BY VARCHAR2(30);
  
  --------------------------------------
  -- コレクション定義
  --------------------------------------
  g_tbl_const_char  tbl_const_char;  -- 文字型の定数(30)
  g_tbl_const_num   tbl_const_num;   -- 数値型の定数(12,4)
    
END C_S9902Q;
/


CREATE OR REPLACE PACKAGE BODY C_S9902Q AS
BEGIN
  DECLARE
  BEGIN
    -------------------------------
    -- 文字型の定数
    -------------------------------
    -- ログ作成単位
    g_tbl_const_char('c_log_type_pg').val             := '1';          -- 実行毎にログ作成
    g_tbl_const_char('c_log_type_date').val           := '2';          -- １日単位でログ作成
    
    /** 共通定数 **/
    g_tbl_const_char('c_glovia_null_string').val      := ' ';          -- GLOVIA標準の空白文字
    g_tbl_const_char('c_topics_blank_string').val     := ' ';          -- TOPICS標準の空白文字
    g_tbl_const_char('c_topics_update_string').val    := '?';          -- TOPICS標準の修正文字
    g_tbl_const_char('c_topics_num_blank_string').val := '0';          -- TOPICS標準の数値文字
    g_tbl_const_char('c_all').val                     := 'ALL';        -- 全て（'ALL'）
    g_tbl_const_char('c_yes_flg').val                 := 'Y';          -- フラグ「Y」
    g_tbl_const_char('c_no_flg').val                  := 'N';          -- フラグ「N」
    g_tbl_const_char('c_on_flg').val                  := '1';          -- フラグON 「1」
    g_tbl_const_char('c_off_flg').val                 := '0';          -- フラグOFF「0」
    g_tbl_const_char('c_connector').val               := '-';          -- 結合子
    g_tbl_const_char('g_max_date').val                := '2099/12/31'; -- 運用最大日付'YYYY/MM/DD形式で指定すること
    
    -- ゾーンコード
    g_tbl_const_char('c_d_zone_cd').val               := '61D0';       -- Ｄゾーンのゾーンコード
    
    -- 手配区分
    g_tbl_const_char('c_order_topics').val            := 'D';          -- TOPICS発注(後補充)
    
    -- かんばん起動管理のステータス
    g_tbl_const_char('c_kanban_status_run').val       := 'R';          -- 実行中
    g_tbl_const_char('c_kanban_status_err').val       := 'E';          -- エラー終了
    g_tbl_const_char('c_kanban_status_end').val       := ' ';          -- 完了(取消も含む）
    
    -- 正展開処理のオプション指定
    g_tbl_const_char('c_bom_bcr_type').val            := 'CUR';        -- "CUR"固定
    g_tbl_const_char('c_bom_sort').val                := 'S';          -- S:BOM_USEQ順 or C:構成品目順 or B:BALOON順
    g_tbl_const_char('c_bom_ml').val                  := 'S';          -- S:１段階 or M:他段階
    
    -- 生産計画RCコード
    g_tbl_const_char('c_rc_code_r').val               := 'R';
    
    -- 後補充フラグ
    g_tbl_const_char('c_const_atohojyu').val          := 'D';          -- 後補充フラグ
    
    -- PeveMacs側テキストファイル作成設定(CSV)
    g_tbl_const_char('c_csv_sprit_char').val          := ',';          -- CSVファイルの区切り文字
    g_tbl_const_char('c_csv_separator_char').val      := '';           -- 囲い文字(なし)
    
    /** TOPICS連携ファイル **/
    -- テキストファイル設定 ◆未設定は''(ブランク)を指定する  NULLにすると正しく動作しなくなる◆
    g_tbl_const_char('c_break_char').val              := '';           -- テキストファイルの区切り文字(なし)
    g_tbl_const_char('c_separator_char').val          := '';           -- 囲い文字(なし)   
    g_tbl_const_char('c_topics_file_ext').val         := '';           -- TOPICS連携ファイルの拡張子(なし)
    
    -- TOPICS連携ファイルの登録マスタ名
    g_tbl_const_char('c_topics_file_shiire_mst').val  := 'USRMNT';     -- 手配仕入先マスタ         (C_S0301Q)
    g_tbl_const_char('c_topics_file_kanban_add').val  := 'KANMNT';     -- かんばん登録マスタ名     (C_S0302Q)
    g_tbl_const_char('c_topics_file_kanban_upd').val  := 'CHGMNT';     -- かんばん変更マスタ名     (C_S0302Q)
    g_tbl_const_char('c_topics_file_syuyosu').val     := 'SCHGMT';     -- 収容数変更マスタ名       (C_S0302Q)
    g_tbl_const_char('c_topics_file_maisu').val       := 'MAIMNT';     -- かんばん設定枚数マスタ名 (C_S0504Q)
    
    -- TOPICS連携ファイルの日付フォーマット
    --g_tbl_const_char('c_topics_date_format').val      := 'YYYYMMDD'; -- 未使用
    g_tbl_const_char('c_topics_date_shortformat').val := 'YYMMDD';
    
    -- TOPICS連携ファイルの送信日時フォーマット
    g_tbl_const_char('c_topics_senddate_format').val  := 'YYMMDDHH24MISS';
    
    -- TOPICS連携ファイル送信のジョブ名
    g_tbl_const_char('c_topics_job_name').val         := 'TOPICS送信';
    
    -- TOPICS連携ファイル受信のジョブ名
    g_tbl_const_char('c_recv_job_name').val           := 'TOPICS後工程発注実績受信';
    
    -- TOPICS連携受信ファイルの種別
    g_tbl_const_char('c_type_nouhin').val             := '1';          -- 納品書の受信ファイル
    g_tbl_const_char('c_type_kanban').val             := '2';          -- かんばんの受信ファイル
    
    -----------------------------
    -- 数値型の定数
    ----------------------------
    -- メンテナンス区分
    g_tbl_const_num('c_mente_kbn_none').val           := 0;         -- メンテナンス区分(変更なし)
    g_tbl_const_num('c_mente_kbn_add').val            := 1;         -- メンテナンス区分(追加)
    g_tbl_const_num('c_mente_kbn_del').val            := 2;         -- メンテナンス区分(削除)
    g_tbl_const_num('c_mente_kbn_upd').val            := 3;         -- メンテナンス区分(修正)
    g_tbl_const_num('c_mente_kbn_bat_add').val        := 5;         -- メンテナンス区分(バッチ追加処理中)
    g_tbl_const_num('c_mente_kbn_bat_del').val        := 6;         -- メンテナンス区分(バッチ削除処理中)
    g_tbl_const_num('c_mente_kbn_bat_upd').val        := 7;         -- メンテナンス区分(バッチ修正処理中)
    
    /*** 全PG共通定数  編集禁止 ***/
    -------------------------------
    -- 文字型の定数
    -------------------------------
    -- 送受信区分（TOPICS送受信JOB実行履歴）
    g_tbl_const_char('c_transfer_send').val           := '1';      -- 送信
    g_tbl_const_char('c_transfer_receive').val        := '2';      -- 受信
    
    -- 処理結果（TOPICS送受信JOB実行履歴） ◆注意  バッチの処理結果コードと若干異なっている
    g_tbl_const_char('c_job_result_ok').val           := '0';          -- 正常
    g_tbl_const_char('c_job_result_none').val         := '1';          -- 処理対象なし
    g_tbl_const_char('c_job_result_warning').val      := '2';          -- 警告終了
    g_tbl_const_char('c_job_result_error').val        := '100';        -- 異常終了
    
    -- 処理結果コード（共通）
    g_tbl_const_char('c_result_normal').val           := '0';      -- 正常
    g_tbl_const_char('c_result_warning').val          := '1';      -- 警告
    g_tbl_const_char('c_result_error').val            := '100';    -- 異常
    
     -- メッセージコード（共通）
    g_tbl_const_char('c_messageid_start').val         := 'X001I';  -- 処理開始
    g_tbl_const_char('c_messageid_normal_end').val    := 'X002I';  -- 正常終了
    g_tbl_const_char('c_messageid_warning_end').val   := 'X008W';  -- 警告終了
    g_tbl_const_char('c_messageid_abort_end').val     := 'X009E';  -- 異常終了
    g_tbl_const_char('c_messageid_syserr').val        := 'X999E';  -- システムエラー
    g_tbl_const_char('c_messageid_freemsg').val       := 'X000I';  -- フリーメッセージ用
    
    -- リソース、ログ拡張子
    g_tbl_const_char('c_bat_resource_id').val         := 'BAT';      -- バッチのリソースID;
    g_tbl_const_char('c_log_ext').val                 := '.log';     -- ログの拡張子;
    
    -- 共通定数
    g_tbl_const_char('c_out_runtime').val             := 'Y';       -- 処理実行時間を出力するフラグ;
    g_tbl_const_char('c_change_date_time').val        := '0830';    -- デフォルト業務日付切替時刻
  
  END;
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.put_line('【システムエラー】C_S9902Q 共通定数が登録されていません');
    RAISE;
END C_S9902Q;
/
show error