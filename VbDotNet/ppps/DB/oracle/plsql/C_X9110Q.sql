CREATE OR REPLACE PACKAGE GLOVIA.C_X9110Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 単位換算係数取得
  概要   : 単位換算係数を取得し、返す。
  名前   : C_X9110Q
  履歴   :
    2014-03-18  FW)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 単位換算係数取得
  FUNCTION fn_get_um_scalar(
    p_um_in             IN  um_gen_s.um_in%TYPE,
    p_um_out            IN  um_gen_s.um_out%TYPE,
    p_default_um_scalar IN  um_gen_s.um_scalar%TYPE DEFAULT 0)
    RETURN um_gen_s.um_scalar%TYPE;

  -- 品目単位換算係数取得
  FUNCTION fn_get_um_itm_scalar(
    p_item              IN  um_itm_s.item%TYPE,
    p_revision          IN  um_itm_s.revision%TYPE,
    p_um_in             IN  um_itm_s.um_itm_in%TYPE,
    p_um_out            IN  um_itm_s.um_itm_out%TYPE,
    p_default_um_scalar IN  um_itm_s.um_itm_scalar%TYPE DEFAULT 0)
    RETURN um_itm_s.um_itm_scalar%TYPE;

  -- 単位換算係数（逆数）取得
  FUNCTION fn_get_inv_um_scalar(
    p_um_in             IN  um_gen_s.um_in%TYPE,
    p_um_out            IN  um_gen_s.um_out%TYPE,
    p_default_um_scalar IN  um_gen_s.um_scalar%TYPE DEFAULT 0)
    RETURN um_gen_s.um_scalar%TYPE;

END C_X9110Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_X9110Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9110Q';

/*******************************************************************************
  タイプ : ファンクション
  機能   : 単位換算係数取得
  概要   : 単位換算係数を取得し、返す。
  名前   : fn_get_um_scalar
--------------------------------------------------------------------------------
  パラメタ一覧
    p_um_in             : IN  変換元単位
    p_um_out            : IN  変換先単位
    p_default_um_scalar : IN  デフォールト単位換算係数
                              ※換算単位の組が未登録の場合に返す値。
                                デフォールト値：0
--------------------------------------------------------------------------------
  返値
    um_gen_s.um_scalar%TYPE : 単位換算係数
*******************************************************************************/
FUNCTION fn_get_um_scalar(
  p_um_in             IN  um_gen_s.um_in%TYPE,
  p_um_out            IN  um_gen_s.um_out%TYPE,
  p_default_um_scalar IN  um_gen_s.um_scalar%TYPE DEFAULT 0)
  RETURN um_gen_s.um_scalar%TYPE
IS

  v_um_scalar         um_gen_s.um_scalar%TYPE;    -- 作業用単位換算係数

BEGIN

  IF p_um_in = p_um_out THEN
  -- 変換元単位と変換先単位が同一の場合

    -- 返値に単位換算係数として１を設定
    v_um_scalar := 1;

  ELSE
  -- 変換元単位と変換先単位が異なる場合

    BEGIN

      -- [一般単位換算（マスタ）]から単位換算係数を取得
      SELECT u.um_scalar
        INTO v_um_scalar
        FROM um_gen_s u
       WHERE u.um_in  = p_um_in
         AND u.um_out = p_um_out;

    EXCEPTION

      WHEN OTHERS THEN

        -- 取得できなかった場合には、デフォールト値を返却
        v_um_scalar := p_default_um_scalar;

    END;

  END IF;

  RETURN v_um_scalar;

END fn_get_um_scalar;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 品目単位換算係数取得
  概要   : 品目の単位換算係数を取得し、返す。
           ただし、品目の単位換算係数が未設定でも、一般単位換算係数が設定されて
           いた場合には、その値をを取得し、返す。
           ※品目の正当性は問わない。
  名前   : fn_get_um_itm_scalar
--------------------------------------------------------------------------------
  パラメタ一覧
    p_item              : IN  品目
    p_revision          : IN  版数
    p_um_in             : IN  変換元単位
    p_um_out            : IN  変換先単位
    p_default_um_scalar : IN  デフォールト単位換算係数
                              ※換算単位の組が未登録の場合に返す値。
                                デフォールト値：0
--------------------------------------------------------------------------------
  返値
    um_itm_s.um_itm_scalar%TYPE : 品目単位換算係数
*******************************************************************************/
FUNCTION fn_get_um_itm_scalar(
  p_item              IN  um_itm_s.item%TYPE,
  p_revision          IN  um_itm_s.revision%TYPE,
  p_um_in             IN  um_itm_s.um_itm_in%TYPE,
  p_um_out            IN  um_itm_s.um_itm_out%TYPE,
  p_default_um_scalar IN  um_itm_s.um_itm_scalar%TYPE DEFAULT 0)
  RETURN um_itm_s.um_itm_scalar%TYPE
IS

  v_um_scalar         um_itm_s.um_itm_scalar%TYPE;  -- 作業用単位換算係数

BEGIN

  -- 単位換算プロシジャを呼出し
  U_UMSCAL(
    p_item      => p_item,
    p_revision  => p_revision,
    p_um_from   => p_um_in,
    p_um_to     => p_um_out,
    p_um_scalar => v_um_scalar);

  IF v_um_scalar = 0 THEN
  -- 単位換算係数が見つからなかった場合

    -- 返値にデフォールト単位換算係数を設定
    v_um_scalar := p_default_um_scalar;

  END IF;

  RETURN v_um_scalar;

END fn_get_um_itm_scalar;

/*******************************************************************************
  タイプ : ファンクション
  機能   : 単位換算係数（逆数）取得
  概要   : 単位換算係数を取得し、その逆数を返す。（単価計算での使用を想定）
  名前   : fn_get_um_scalar
--------------------------------------------------------------------------------
  パラメタ一覧
    p_um_in             : IN  変換元単位
    p_um_out            : IN  変換先単位
    p_default_um_scalar : IN  デフォールト単位換算係数
                              ※換算単位の組が未登録の場合に返す値。
                                デフォールト値：0
--------------------------------------------------------------------------------
  返値
    um_gen_s.um_scalar%TYPE : 単位換算係数（逆数）
*******************************************************************************/
FUNCTION fn_get_inv_um_scalar(
  p_um_in             IN  um_gen_s.um_in%TYPE,
  p_um_out            IN  um_gen_s.um_out%TYPE,
  p_default_um_scalar IN  um_gen_s.um_scalar%TYPE DEFAULT 0)
  RETURN um_gen_s.um_scalar%TYPE
IS

  v_um_scalar         um_gen_s.um_scalar%TYPE;    -- 作業用単位換算係数
  v_inv_um_scalar     um_gen_s.um_scalar%TYPE;    -- 作業用単位換算係数（逆数）

BEGIN

  -- 単位換算係数を取得
  v_um_scalar := fn_get_um_scalar(p_um_in, p_um_out, p_default_um_scalar);

  IF v_um_scalar IN (p_default_um_scalar, 0, 1) THEN
  -- 単位換算係数の値がデフォールト値かゼロか１の場合

    -- 返値に単位換算係数をそのまま設定
    v_inv_um_scalar := v_um_scalar;

  ELSE

    -- 返値に単位換算係数の逆数を設定
    v_inv_um_scalar := 1 / v_um_scalar;

  END IF;

  RETURN v_inv_um_scalar;

END fn_get_inv_um_scalar;

END C_X9110Q;
/
