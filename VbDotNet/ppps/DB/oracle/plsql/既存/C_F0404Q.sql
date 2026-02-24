CREATE OR REPLACE PACKAGE C_F0404Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ原価繰越
  概要   : 原価をFTR（翌期）からSTD（標準）に繰り越す。
  名前   : C_F0404Q
  履歴   :
    2010-08-27  CR)ISHIGURO  流用新規  V1.001  CTROFIM  A-OT10-121
     1) [品目マスタ].user_num3に[品目原価].user_num3の値を設定する。
     2) [品目原価]が存在しない場合は、[品目マスタ].user_num3をゼロクリアする。
*******************************************************************************/
/**********************    MRD 255 BY ANIL SHARMA     ************/
-- LAST CHANGED BY ANIL SHARMA ON 3/18/99 FOR ITEM PLANNING AT MASTER LOCATION
--- LEVEL FIM POSTING AND GET_ITRM_COST WERE CHANGED
/*****************************                                    */
--CREATE OR REPLACE PACKAGE  CTROFIM IS

  PROCEDURE fim_posting(
    p_ccn         ccn.ccn%TYPE,
    p_ref_bcr     bom.bcr_type%TYPE,
    p_alt_bcr     bom.bcr_type%TYPE,
    p_fin_seq     mm_fdet.mm_fin_seq%TYPE,
    p_net_chg     VARCHAR2 DEFAULT 'N',
    p_error_id    NUMBER,
    p_fin_detail  IN OUT CHAR);

  /* For debugging only must remove */
  /* procedure debug_proc(p_comment varchar2); */
  g_name      VARCHAR2(2) := 'CH'; --JSC
  g_no        NUMBER := 1;

--END ctrofim;
END C_F0404Q;
/

CREATE OR REPLACE PACKAGE BODY C_F0404Q AS
--CREATE OR REPLACE PACKAGE BODY ctrofim  IS

  PROIV_NULL            CONSTANT VARCHAR2(1) := ' ';
  proiv_zero_date       DATE;
  net_change            VARCHAR2(1);
  row_exist             CHAR;
  g_msg                 VARCHAR2(255);

  /* JSC above are not used */
  --Similar to global logic COSTEQU stored in a record format

  mm_item_rev           NUMBER := 1;

  gl                    GDEF.CostEquRecType;
  g_fin_detail          CHAR;

  g_fin_seq             mm_fin.mm_fin_seq%TYPE;
  g_fdet_seq            mm_fdet.mm_fdet_seq%TYPE := '0';

  g_mm_fdet_amt         GDEF.ItemCostTabTyp;

  g_old_cost_rec        cost_itm%ROWTYPE;
  g_new_cost_rec        cost_itm%ROWTYPE;

  g_old_cost            GDEF.ItemCostTabTyp;
  g_new_cost            GDEF.ItemCostTabTyp;
  g_cost_var            GDEF.ItemCostTabTyp;

  /* JSC new variables */
  g_ccn                 ccn.ccn%TYPE;
  g_bcr_type            bom.bcr_type%TYPE;
  g_fin_type            mm_fdet.mm_fin_type%TYPE := 'COST_R/O';
  g_fdet_ref2           mm_fdet.ref2_id%TYPE := mm_item_rev;
  my_err_code           NUMBER;
  my_err_msg            VARCHAR2(60);
  g_currency            ccn.currency%TYPE;

  /* Forward declaration for all procedures */

  PROCEDURE update_mlfim (
    p_item         item.item%TYPE,
    p_revision     item.revision%TYPE,
    p_agc          item_ccn.agc%TYPE);

  PROCEDURE add_mm_fdet(
    p_mas_loc      mas_loc.mas_loc%TYPE,
    p_item         item.item%TYPE,
    p_revision     item.revision%TYPE,
    p_agc          item_ccn.agc%TYPE,
    p_sum_oh_qty   item_ml.sum_oh_qty%TYPE);

  PROCEDURE add_mm_famt(
    p_famt_seq     NUMBER);

  /* Declaration to delete operation cost(cost_opr and cst_odet) records. */

  FUNCTION get_cost_itm(
    p_cost_itm_rec  IN OUT cost_itm%ROWTYPE,
    p_item          item.item%TYPE,
    p_revision      item.revision%TYPE,
    p_bcr_type      bom.bcr_type%TYPE,
    p_bcr_alt       bom.bcr_alt%TYPE)
    RETURN BOOLEAN;

/* JSC new procedure disable in production */
PROCEDURE debug_proc(p_comment VARCHAR2) IS

BEGIN

  /* INSERT INTO JSC_ERROR values (g_no ||':'||p_comment);
  g_no := g_no + 1; */
  NULL;

END debug_proc;

PROCEDURE fim_posting(
  p_ccn         ccn.ccn%TYPE,
  p_ref_bcr     bom.bcr_type%TYPE,
  p_alt_bcr     bom.bcr_type%TYPE,
  p_fin_seq     mm_fdet.mm_fin_seq%TYPE,
  p_net_chg     VARCHAR2 DEFAULT 'N',
  p_error_id    NUMBER,
  p_fin_detail  IN OUT CHAR)
IS

  v_cost_var_exist      BOOLEAN;
  v_agc                 item_ccn.agc%TYPE;
  v_sign                NUMBER := 1;
  v_alt_exists          BOOLEAN;
  v_std_cost            item_ccn.std_cost%TYPE;
  -- 2010-08-27 cr)ishiguro add-start v1.001
  v_buy_std_cost        item_ccn.user_num3%TYPE;
  -- 2010-08-27 cr)ishiguro add-end

  CURSOR fim_cursor IS
    SELECT *
      FROM cost_itm
     WHERE ccn = p_ccn
       AND bcr_type = p_ref_bcr
       AND ( p_net_chg = 'N'
         OR  ( item_cost_error_at_this_level != p_error_id
           AND item_cost_error_at_lower_level != p_error_id ) )
       AND EXISTS (
             SELECT 'TRUE'
               FROM v_itmccn
              WHERE cost_itm.ccn = v_itmccn.ccn
                AND cost_itm.item = v_itmccn.item
                AND cost_itm.revision = v_itmccn.revision
                AND v_itmccn.cost_method = 'STD'
                AND cost_itm.bcr_alt = v_itmccn.bcr_alt); -- JSC may need modifications

BEGIN

  g_no := 900;
  g_msg := ' ';

  /* Initializing constant's and variables that are used globally */
  GLOGIC.costequ(gl);   --cost elements array number
  g_ccn        := p_ccn;
  g_fin_seq    := p_fin_seq;
  g_fin_detail := p_fin_detail;

  IF p_net_chg = 'N' AND p_ref_bcr != 'STD' THEN
    v_sign := -1;
  END IF;

  SELECT currency
    INTO g_currency
    FROM ccn
   WHERE ccn = g_ccn;

  FOR ct_index IN fim_cursor LOOP

    /* No better choice than this to fill up the array */
    g_new_cost(1)  := NVL(ct_index.item_cost1, 0);
    g_new_cost(2)  := NVL(ct_index.item_cost2, 0);
    g_new_cost(3)  := NVL(ct_index.item_cost3, 0);
    g_new_cost(4)  := NVL(ct_index.item_cost4, 0);
    g_new_cost(5)  := NVL(ct_index.item_cost5, 0);
    g_new_cost(6)  := NVL(ct_index.item_cost6, 0);
    g_new_cost(7)  := NVL(ct_index.item_cost7, 0);
    g_new_cost(8)  := NVL(ct_index.item_cost8, 0);
    g_new_cost(9)  := NVL(ct_index.item_cost9, 0);
    g_new_cost(10) := NVL(ct_index.item_cost10, 0);
    g_new_cost(11) := NVL(ct_index.item_cost11, 0);
    g_new_cost(12) := NVL(ct_index.item_cost12, 0);
    g_new_cost(13) := NVL(ct_index.item_cost13, 0);
    g_new_cost(14) := NVL(ct_index.item_cost14, 0);
    g_new_cost(15) := NVL(ct_index.item_cost15, 0);
    g_new_cost(16) := NVL(ct_index.item_cost16, 0);
    g_new_cost(17) := NVL(ct_index.item_cost17, 0);
    g_new_cost(18) := NVL(ct_index.item_cost18, 0);
    g_new_cost(19) := NVL(ct_index.item_cost19, 0);
    g_new_cost(20) := NVL(ct_index.item_cost20, 0);
    g_new_cost(21) := NVL(ct_index.item_cost21, 0);
    g_new_cost(22) := NVL(ct_index.item_cost22, 0);
    g_new_cost(23) := NVL(ct_index.item_cost23, 0);
    g_new_cost(24) := NVL(ct_index.item_cost24, 0);

    /* JSC */
    v_alt_exists :=
      get_cost_itm(
        g_old_cost_rec,
        ct_index.item,
        ct_index.revision,
        p_alt_bcr,
        ct_index.bcr_alt);

    IF p_net_chg = 'N' AND p_alt_bcr = 'STD' THEN
      IF v_alt_exists THEN
        GOTO posted;
      ELSE
        v_std_cost := 0;
        -- 2010-08-27 cr)ishiguro add-start v1.001
        v_buy_std_cost := 0;
        -- 2010-08-27 cr)ishiguro add-end
      END IF;
    ELSE
      v_std_cost := g_new_cost(gl.G_SUM_COST);
      -- 2010-08-27 cr)ishiguro add-start v1.001
      v_buy_std_cost := NVL(ct_index.user_num3, 0);
      -- 2010-08-27 cr)ishiguro add-end
    END IF;

    CTGLOBAL.setarri_item_cost(g_old_cost, g_old_cost_rec);

    --update std_cost in item_ccn file if type is 'std' and alt is ''
    BEGIN

      IF ct_index.bcr_alt = ' ' THEN

        UPDATE item_ccn
           -- 2010-08-27 cr)ishiguro mod-start v1.001
--         SET std_cost = v_std_cost
           SET std_cost = v_std_cost,
               user_num3 = v_buy_std_cost
           -- 2010-08-27 cr)ishiguro mod-end
         WHERE ccn = g_ccn
           AND item = ct_index.item
           AND revision = ct_index.revision
           AND cost_method = 'STD';

        v_cost_var_exist := FALSE;

        FOR i IN 1..gl.G_SUM_COST LOOP
          g_cost_var(i) := ROUND(v_sign * (g_new_cost(i) - g_old_cost(i)), 4);
          IF g_cost_var(i) != 0 THEN
            v_cost_var_exist := TRUE;
          END IF;
        END LOOP;

        IF v_cost_var_exist = TRUE THEN

          BEGIN
            SELECT agc
              INTO v_agc
              FROM item_ccn
             WHERE ccn = g_ccn
               AND item = ct_index.item
               AND revision = ct_index.revision
               AND cost_method = 'STD';
          EXCEPTION
            WHEN NO_DATA_FOUND THEN
              NULL;
          END;

          -- Update FIM whenever there was a cost variance
          update_mlfim(ct_index.item, ct_index.revision, v_agc);

        END IF;  -- cost variation

      ELSE

        UPDATE itccalt
           -- 2010-08-27 cr)ishiguro mod-start v1.001
--         SET std_cost = v_std_cost
           SET std_cost = v_std_cost,
               user_num3 = v_buy_std_cost
           -- 2010-08-27 cr)ishiguro mod-end
         WHERE ccn = g_ccn
           AND item = ct_index.item
           AND revision = ct_index.revision
           AND bcr_alt = ct_index.bcr_alt
           AND cost_method = 'STD';

      END IF;

    END;

  <<posted>>
    NULL;
  END LOOP; --end cursor loop

  p_fin_detail := g_fin_detail;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    NULL;

END fim_posting;

/* Procedure for fim updates when there is a cost variance during  *
 * rollup. Uses a cursor for all master location that are affected *
 * one fim detail posting for each master location when overhead   *
 * qty is empty        in the item_ml table                        */
PROCEDURE update_mlfim (
  p_item      item.item%TYPE,
  p_revision  item.revision%TYPE,
  p_agc       item_ccn.agc%TYPE)
IS

  CURSOR mlfim_cursor IS
    SELECT mas_loc, sum_oh_qty
      FROM item_ml
     WHERE ccn = g_ccn
       AND item = p_item
       AND revision = p_revision
       AND mas_loc IN (
             SELECT mas_loc
               FROM mas_loc
              WHERE ccn = g_ccn)
       AND sum_oh_qty != 0;

BEGIN

  FOR ml_index IN mlfim_cursor LOOP
    --add fim detail record
    add_mm_fdet(
      ml_index.mas_loc,
      p_item,
      p_revision,
      p_agc,
      ml_index.sum_oh_qty);
  END LOOP;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    NULL;
END update_mlfim;

/* Add a fim detail record to mm_fdet table for the variance cost */
PROCEDURE add_mm_fdet(
  p_mas_loc     mas_loc.mas_loc%TYPE,
  p_item        item.item%TYPE,
  p_revision    item.revision%TYPE,
  p_agc         item_ccn.agc%TYPE,
  p_sum_oh_qty  item_ml.sum_oh_qty%TYPE)
IS

BEGIN

  --new fdet sequence number
  g_fdet_seq := LPAD(TO_CHAR(GLOVIA_TO_NUMBER(g_fdet_seq) + 1), 8,' ');
  g_mm_fdet_amt(gl.G_SUM_COST) := 0;

  FOR i in 1..20 LOOP

    IF g_cost_var(i) != 0 THEN
      g_mm_fdet_amt(i) := f_round(p_sum_oh_qty * g_cost_var(i),g_currency);
      add_mm_famt(i);
      g_mm_fdet_amt(gl.G_SUM_COST) :=
        g_mm_fdet_amt(gl.G_SUM_COST) + g_mm_fdet_amt(i);
    END IF;

  END LOOP;

  IF g_mm_fdet_amt(gl.G_SUM_COST) != 0 THEN
    add_mm_famt(gl.G_SUM_COST);
  END IF;

  INSERT
    INTO mm_fdet(
         ccn,
         mm_fin_seq,
         mm_fdet_seq,
         mm_fin_type,
         agc,
         qty,
         ref2_id,
         item,
         revision,
         mas_loc)
  VALUES (
         g_ccn,
         g_fin_seq,
         g_fdet_seq,
         g_fin_type,
         p_agc,
         p_sum_oh_qty,
         g_fdet_ref2,
         p_item,
         p_revision,
         p_mas_loc);

  g_fin_detail := 'Y';

END add_mm_fdet;

/* Procedure to post amount detail to mm_famt */
PROCEDURE add_mm_famt(p_famt_seq NUMBER) IS

  v_famt_seq            mm_famt.mm_famt_seq%TYPE;

BEGIN

  v_famt_seq := LPAD(TO_CHAR(p_famt_seq), 4, ' ');

  INSERT
    INTO mm_famt(
         ccn,
         mm_fin_seq,
         mm_fdet_seq,
         mm_famt_seq,
         amt1)
  VALUES (
         g_ccn,
         g_fin_seq,
         g_fdet_seq,
         v_famt_seq,
         g_mm_fdet_amt(p_famt_seq));

END add_mm_famt;

FUNCTION get_cost_itm(
  p_cost_itm_rec  IN OUT cost_itm%ROWTYPE,
  p_item          item.item%TYPE,
  p_revision      item.revision%TYPE,
  p_bcr_type      bom.bcr_type%TYPE,
  p_bcr_alt       bom.bcr_alt%TYPE)
  RETURN BOOLEAN
IS

  lv_rec                cost_itm%ROWTYPE;

BEGIN

  SELECT *
    INTO p_cost_itm_rec
    FROM cost_itm
   WHERE ccn = g_ccn
     AND bcr_type = p_bcr_type
     AND item = p_item
     AND revision = p_revision
     AND bcr_alt = p_bcr_alt;

  RETURN TRUE;

EXCEPTION

  WHEN OTHERS THEN
    p_cost_itm_rec := lv_rec;
    RETURN FALSE;

END get_cost_itm;

--END ctrofim;
END C_F0404Q;
/
