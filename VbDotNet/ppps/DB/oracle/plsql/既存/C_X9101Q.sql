CREATE OR REPLACE PACKAGE C_X9101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日付取得
  概要   : 業務日付、暦日等々を取得し、返す。
  名前   : C_X9101Q
  履歴   :
    2010-05-17  CR)OSHIO  新規作成  V1.001
    2010-06-11  CR)ISHIGURO   修正  V1.002
                - １次処理として、[会社コード処理グループ]ユーザ英字３(1,8)から
                  業務日付を取得するように仕様変更。取得できなかった場合は、
                  従来仕様で動作する。
*******************************************************************************/

  -- 業務日付取得
  FUNCTION fn_get_peve_date(p_ccn IN VARCHAR2) RETURN DATE;

END C_X9101Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9101Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9101Q';
  c_ccn_tg_seq_mat_move CONSTANT VARCHAR2(2) := '07';     -- 処理グループ：材料移動
  c_mas_loc_all         CONSTANT VARCHAR2(3) := 'ALL';    -- マスタLOC：ALL
  c_change_date_time    CONSTANT VARCHAR2(4) := '0830';   -- デフォールト業務日付切替時刻

/*******************************************************************************
  タイプ : ファンクション
  機能   : 業務日付取得
  概要   : 業務日付を取得し、返す。
  名前   : fn_get_peve_date
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
--------------------------------------------------------------------------------
  返り値
    DATE : 業務日付
*******************************************************************************/
FUNCTION fn_get_peve_date(p_ccn IN VARCHAR2) RETURN DATE IS

  v_peve_date           DATE;                       -- 作業用業務日付
  v_change_date_time    VARCHAR2(4);                -- 作業用業務日付切替時刻
  v_dummy_date          DATE;                       -- 日付変数テスト用

BEGIN

  BEGIN

    -- [会社コード処理グループ]から業務日付を取得
    SELECT TO_DATE(SUBSTR(c.user_alpha3, 1, 8), 'YYYYMMDD')
      INTO v_peve_date
      FROM ccn_tg c
     WHERE c.ccn        = p_ccn
       AND c.ccn_tg_seq = c_ccn_tg_seq_mat_move;

  EXCEPTION

    WHEN OTHERS THEN
    -- 業務日付（文字列）の日付変換に失敗した場合

      BEGIN

        -- 汎用マスタから業務日付切替時刻を取得（同時に日付変換チェック）
        SELECT x.characters_short1,
               TO_DATE('0101' || x.characters_short1, 'MMDDHH24MI')
          INTO v_change_date_time,
               v_dummy_date
          FROM C_X107D x
         WHERE x.ccn       = p_ccn
           AND x.mas_loc   = c_mas_loc_all
           AND x.code_key1 = 'BUSINESS_DATE'
           AND x.code_key2 = 'CHANGE_HOUR';

      EXCEPTION

        WHEN OTHERS THEN
        -- 業務日付切替時刻が設定されていなかった場合
        -- （存在しなかった場合、または、日付変換で失敗した場合）

          -- デフォールトの業務日付切替時刻を設定
          v_change_date_time := c_change_date_time;

      END;

      v_peve_date := SYSDATE;

      IF TO_CHAR(v_peve_date, 'HH24MI') < v_change_date_time THEN
      -- 業務日付切替時刻前の場合

        -- 業務日付を前日に補正
        v_peve_date := v_peve_date - 1;

      END IF;

      -- 時刻を00:00:00に補正
      v_peve_date := TRUNC(v_peve_date);

  END;

  RETURN v_peve_date;

END fn_get_peve_date;

END C_X9101Q;
/

