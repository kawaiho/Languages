CREATE OR REPLACE PACKAGE C_X9108Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 業務年度取得
  概要   : 業務年度を取得し、返す。
  名前   : C_X9108Q
  履歴   :
    2010-05-26  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 業務年度取得
  FUNCTION fn_get_peve_year(p_ccn IN VARCHAR2) RETURN VARCHAR2;

END C_X9108Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9108Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9108Q';
  c_ccn_tg_seq_mat_move CONSTANT VARCHAR2(2) := '07';   -- CCN処理Grp：材料移動
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列

/*******************************************************************************
  タイプ : ファンクション
  機能   : 業務年度取得
  概要   : 業務年度を取得し、返す。
  名前   : fn_get_peve_year
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
--------------------------------------------------------------------------------
  返り値
    VARCHAR2(4) : 業務年度（編集形式「YYYY」）
                  ただし、エラー時（レコードなしまたは未設定）は空白１文字
*******************************************************************************/
FUNCTION fn_get_peve_year(p_ccn IN VARCHAR2) RETURN VARCHAR2 IS

  v_peve_year           VARCHAR2(4);                -- 作業用業務年度
  v_dummy_year          DATE;                       -- 変換テスト用年月

BEGIN

  BEGIN

    -- [会社コード処理グループ]から業務年度を取得
    SELECT SUBSTR(c.user_alpha1, 1, 4),
           TO_DATE(SUBSTR(c.user_alpha1, 1, 4), 'YYYY')
      INTO v_peve_year,
           v_dummy_year
      FROM ccn_tg c
     WHERE c.ccn        = p_ccn
       AND c.ccn_tg_seq = c_ccn_tg_seq_mat_move
       AND RTRIM(SUBSTR(c.user_alpha1, 1, 4), ' ') IS NOT NULL;

  EXCEPTION

    WHEN OTHERS THEN
    -- [会社コード処理グループ]に業務年度が設定されていなかった場合、
    -- または、年度の日付変換に失敗した場合

      -- エラー時の値として空白１文字を設定
      v_peve_year := c_glovia_null_string;

  END;

  RETURN v_peve_year;

END fn_get_peve_year;

END C_X9108Q;
/

