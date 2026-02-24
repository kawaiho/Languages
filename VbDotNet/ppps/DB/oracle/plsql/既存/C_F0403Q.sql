CREATE OR REPLACE PACKAGE C_F0403Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ原価繰越
  概要   : 原価をFTR（翌期）からSTD（標準）に繰り越す。
  名前   : C_F0403Q
  履歴   :
    2010-08-27  CR)ISHIGURO  流用新規  V1.001  CTCROVU  A-OT10-121
     1) CTROFIM.fim_postingの代わりに、C_F0404Q.fim_postingを呼び出す。
*******************************************************************************/
-- 4plus version
/* Package for cost roll over adapted from ctcopyu

Outline of Design

   Non Net Change
1. Delete tmp_bcr
2. Copy STD to tmp_bcr
3. Delete STD
    Copy src_bcr to STD and Post FIM
    Set Flag Not Eligible for Cost Rollover
4. Delete src_bcr. If src = FTR then delete only what is available in STD.

   Net Change
1. Delete src_bcr  for what is available in STD
 . Post FIM
 . Copy FTR to STD
2. Delete src_bcr  for what is available in STD

Commit after each of the above steps.
Code with a view to use multiple processors to
Handle each of the above steps on one or a group of tables, commit after all are done.
If possible a table should be allowed to be handled by multiple processes.
PRO IV will call Ctcrovu.Main(p_ccn, p_from_bcr, p_as_of_date, p_bom_rtg char(1))

*/

/*
** Solution 23081(see '23081soln revision')
** BOM_UP is obsoleted in 9.+ version.
** All procedures that uses/updates the BOM_UP will be removed.
*/

--CREATE OR REPLACE PACKAGE CTCROVU IS

  PROCEDURE p_commit;

  PROCEDURE main(
    p_ccn         ccn.ccn%TYPE,
    p_from_bcr    bom.bcr_type%TYPE,
    p_as_of_date  VARCHAR2,
    p_bom_rtg     CHAR,
    p_opr         mm_fin.usr_%TYPE);

  /* JSC Delete Declarations */

  PROCEDURE del_cost_itm(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_cst_idet(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_bom_hdr(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_rtg_hdr(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_bom(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_bom_ref(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  -- 23081soln revision: start
  -- PROCEDURE del_rtg_bom(
  --    ct_ccn        ccn.ccn%TYPE,
  --    ct_bcr_type   bom.bcr_type%TYPE);
  -- 23081soln revision: end

  PROCEDURE del_routing(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_rtg_add(
    ct_ccn        ccn.ccn%TYPE,
    ct_bcr_type   bom.bcr_type%TYPE);

  PROCEDURE del_rtg_text(
    ct_ccn       ccn.ccn%TYPE,
    ct_bcr_type  bom.bcr_type%TYPE);

  PROCEDURE del_rtg_tool(
    ct_ccn       ccn.ccn%TYPE,
    ct_bcr_type  bom.bcr_type%TYPE);

  PROCEDURE del_cost_opr(
    ct_ccn       ccn.ccn%TYPE,
    ct_bcr_type  bom.bcr_type%TYPE);

  PROCEDURE del_cst_odet(
    ct_ccn       ccn.ccn%TYPE,
    ct_bcr_type  bom.bcr_type%TYPE);

  /* Declaration to copy records */

  PROCEDURE copy_cost_itm(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_cst_idet(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_bom_hdr(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_rtg_hdr(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_bom(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_bom_ref(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  -- 23081soln revision: start
  -- PROCEDURE create_bom_up(
  --    p_ccn         ccn.ccn%TYPE,
  --    p_for_bcr     bom.bcr_type%TYPE);
  --
  -- PROCEDURE create_rtg_bom(
  --    p_ccn         ccn.ccn%TYPE,
  --    p_for_bcr     bom.bcr_type%TYPE);
  -- 23081soln revision: end

  PROCEDURE copy_routing(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_rtg_add(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_rtg_text(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_rtg_tool(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_cost_opr(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

  PROCEDURE copy_cst_odet(
    p_ccn       ccn.ccn%TYPE,
    p_from_bcr  bom.bcr_type%TYPE,
    p_to_bcr    bom.bcr_type%TYPE);

--END CTCROVU;
END C_F0403Q;
/

CREATE OR REPLACE PACKAGE BODY C_F0403Q AS
--CREATE OR REPLACE PACKAGE BODY CTCROVU IS

   PROIV_NULL     CONSTANT VARCHAR2(1) := ' ';
   g_error_id     ccn.ftr_error_rollup_id%TYPE;
   g_ccn          ccn.ccn%TYPE;
   g_as_of_date   DATE;
   g_bom_rtg      VARCHAR2(1);
   g_ok_date      DATE := TO_DATE('01/01/1800', 'MM/DD/YYYY');
   g_del_cond     CHAR(1) := 'N';
   g_final_step   CHAR;
   g_net_chg      ccn.net_chg_cost_rollup_active%TYPE;
   g_fin_detail   CHAR;
   g_small_date   CONSTANT DATE := TO_DATE('01011800', 'MMDDYYYY');
   g_big_date     CONSTANT DATE := TO_DATE('12314000', 'MMDDYYYY');
   g_mm_fin_seq   mm_fin.mm_fin_seq%TYPE;
   g_msg          VARCHAR2(255);
/* g_no           number; */

/* JSC new procedure disable in production*/
PROCEDURE debug_proc(p_comment VARCHAR2) IS

BEGIN
  /*
  INSERT INTO JSC_ERROR values (g_no ||':'||p_comment);
  g_no := g_no + 1;
  */
  NULL;
END debug_proc;

/*  delete records from all relevent tables */

PROCEDURE ctcrovu_delete(
  p_ccn      ccn.ccn%TYPE,
  p_del_bcr  bom.bcr_type%TYPE);

/*JSC  Delete Procedures. Delete Conditional clause added which is applicable to FTR only.*/

PROCEDURE del_cost_itm(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM cost_itm
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( ct_bcr_type != 'FTR'
       OR  g_del_cond = 'N'
       OR  ( item_cost_error_at_this_level != g_error_id
         AND item_cost_error_at_lower_level != g_error_id ) );

END del_cost_itm;

PROCEDURE del_cst_idet(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  /* delete cst_idet unconditionally or delete if FTR and cost exists in STD*/
  DELETE
    FROM cst_idet
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_cst_idet;

PROCEDURE del_bom_hdr(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM bom_hdr
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_bom_hdr;

PROCEDURE del_rtg_hdr(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM rtg_hdr
   WHERE ccn = ct_ccn
     AND bcr_type =   ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  (ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_rtg_hdr;

PROCEDURE del_bom(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM bom
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_bom;

PROCEDURE del_bom_ref(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM bom_ref
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_bom_ref;

-- 23081soln revision: start
-- PROCEDURE del_bom_up (
--    ct_ccn        ccn.ccn%TYPE,
--    ct_bcr_type   bom.bcr_type%TYPE)
-- IS
-- BEGIN
--    DELETE FROM bom_up
--    WHERE ccn = ct_ccn
--      AND bcr_type = ct_bcr_type
--    AND ((g_del_cond = 'N') OR
--          ((ct_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));
-- END del_bom_up;
--
-- PROCEDURE del_rtg_bom (
--    ct_ccn        ccn.ccn%TYPE,
--    ct_bcr_type   bom.bcr_type%TYPE)
-- IS
-- BEGIN
--    DELETE FROM rtg_bom
--    WHERE ccn = ct_ccn
--      AND bcr_type = ct_bcr_type
--      AND ((g_del_cond = 'N') OR
--          ((ct_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));
-- END del_rtg_bom;
-- 23081soln revision: end

PROCEDURE del_routing(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM ROUTING
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_routing;

PROCEDURE del_rtg_add(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM RTG_ADD
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_rtg_add;

PROCEDURE del_rtg_text(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM RTG_TEXT
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_rtg_text;

PROCEDURE del_rtg_tool(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM RTG_TOOL
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_rtg_tool;

PROCEDURE del_cost_opr(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM cost_opr
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_cost_opr;

PROCEDURE del_cst_odet(
  ct_ccn        ccn.ccn%TYPE,
  ct_bcr_type   bom.bcr_type%TYPE)
IS

BEGIN

  DELETE
    FROM cst_odet
   WHERE ccn = ct_ccn
     AND bcr_type = ct_bcr_type
     AND ( g_del_cond = 'N'
       OR  ( ct_bcr_type = 'FTR'
         AND f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 ) );

END del_cst_odet;

/* JSC copy procedures */

/* Copy records for all relevent tables */

PROCEDURE ctcrovu_copy (
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE);

PROCEDURE copy_cost_itm(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO cost_itm(
         ccn, bcr_type, item, revision, bcr_alt, cost_asof, cost_description,
         cost_manual, cost_scrap_pct, cc, cost_rollup_date,
         item_cost1, item_cost2, item_cost3, item_cost4, item_cost5,
         item_cost6, item_cost7, item_cost8, item_cost9, item_cost10,
         item_cost11, item_cost12, item_cost13, item_cost14, item_cost15,
         item_cost16, item_cost17, item_cost18, item_cost19, item_cost20,
         item_cost21, item_cost22, item_cost23, item_cost24,
         item_has_oper_costs, item_cost_error_at_this_level,
         item_cost_error_at_lower_level, user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs)
  SELECT p_ccn,
         DECODE(p_to_bcr, 'STD', f_cost_error(g_error_id,
                                              item_cost_error_at_this_level,
                                              item_cost_error_at_lower_level),
           p_to_bcr),
         item, revision, bcr_alt, cost_asof, cost_description, cost_manual,
         cost_scrap_pct, cc, cost_rollup_date,
         item_cost1, item_cost2, item_cost3, item_cost4, item_cost5,
         item_cost6, item_cost7, item_cost8, item_cost9, item_cost10,
         item_cost11, item_cost12, item_cost13, item_cost14, item_cost15,
         item_cost16, item_cost17, item_cost18, item_cost19, item_cost20,
         item_cost21, item_cost22, item_cost23, item_cost24,
         item_has_oper_costs, item_cost_error_at_this_level,
         item_cost_error_at_lower_level, user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs
    FROM cost_itm
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  ( item_cost_error_at_this_level != g_error_id
         AND item_cost_error_at_lower_level != g_error_id ) );

END copy_cost_itm;

PROCEDURE copy_cst_idet(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO cst_idet(
         ccn, bcr_type, item, revision, bcr_alt,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM cst_idet
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_cst_idet;

PROCEDURE copy_bom_hdr(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO bom_hdr(
         ccn, bcr_type, item, revision, bcr_alt,
         bom_description, bom_increment, bom_lastseq, bom_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         bom_description, bom_increment, bom_lastseq, bom_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom_hdr
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_bom_hdr;

/* Procedure to copy rtg_hdr records. */
PROCEDURE copy_rtg_hdr(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO rtg_hdr(
         ccn, bcr_type, item, revision, bcr_alt,
         rtg_description, rtg_increment, rtg_lastseq, rtg_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         rtg_description, rtg_increment, rtg_lastseq, rtg_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_hdr
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_rtg_hdr;

PROCEDURE copy_bom(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO bom(
         ccn, bcr_type, item, revision, bcr_alt, bom_useq, alt_comp,
         balloon, comp_item, comp_qty, comp_rev, comp_shrink_pct, ecn, ecndate,
         effbeg, effend, engstat, lto, operation, zz_checked, ref_des_qty,
         backflush, commit_, print, refdes_rec, zz_bom_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, bom_useq, alt_comp,
         balloon, comp_item, comp_qty, comp_rev, comp_shrink_pct, ecn, ecndate,
         effbeg, effend, engstat, lto, operation, zz_checked, ref_des_qty,
         backflush, commit_, print, refdes_rec, zz_bom_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( g_bom_rtg != 'Y'
       OR  g_as_of_date BETWEEN NVL(effbeg, g_small_date)
              AND NVL(effend, g_big_date) )
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

  -- JSC not efficent. Find better method
  IF p_to_bcr = 'STD' THEN

    UPDATE bom
       SET operation = PROIV_NULL
     WHERE ccn = p_ccn
       AND bcr_type = 'STD'
       AND NOT EXISTS (
             SELECT 'TRUE'
               FROM routing
              WHERE ccn       = bom.ccn
                AND bcr_type  = bom.bcr_type
                AND item      = bom.item
                AND revision  = bom.revision
                AND bcr_alt   = bom.bcr_alt
                AND operation = bom.operation);
  END IF;

END copy_bom;

/* Procedure to copy bom_ref records. */
PROCEDURE copy_bom_ref(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO bom_ref(
         ccn, bcr_type, item, revision, bcr_alt, bom_useq,
         bom_refdes, description, qty,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision,
                  bcr_alt, 'BOM', bom_useq),
         item, revision, bcr_alt, bom_useq,
         bom_refdes, description, qty,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom_ref
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision,
                         bcr_alt, 'BOM', bom_useq);

END copy_bom_ref;

-- 23081soln revision: start
-- /* This is not copy but creation from bom. May need change */
-- PROCEDURE create_bom_up (
--    p_ccn       ccn.ccn%TYPE,
--    p_for_bcr   bom.bcr_type%TYPE)
-- IS
-- BEGIN
--   INSERT INTO bom_up (
--     ccn, bom_comp_item, bom_comp_rev, bcr_type, alt_comp, item, revision, bcr_alt, bom_useq,
--     user_alpha1, user_alpha2, user_alpha3, user_num1, user_num2, user_num3, user_date, user_time)
--   (SELECT p_ccn, comp_item, comp_rev, p_for_bcr, alt_comp, item, revision, bcr_alt, bom_useq,
--           user_alpha1, user_alpha2, user_alpha3, user_num1, user_num2, user_num3, user_date, user_time
--      FROM bom
--     WHERE ccn = p_ccn
--       AND bcr_type = p_for_bcr);
-- END create_bom_up;
--
-- /* This is not copy but creation from BOM  */
-- PROCEDURE create_rtg_bom (
--   p_ccn       ccn.ccn%TYPE,
--   p_for_bcr   bom.bcr_type%TYPE)
-- IS
-- BEGIN
--   INSERT INTO rtg_bom (
--     ccn, item, revision, bcr_type, bcr_alt, operation, bom_useq)
--   (SELECT p_ccn, b.item, b.revision, p_for_bcr, b.bcr_alt, b.operation, b.bom_useq
--      FROM bom b
--     WHERE b.ccn = p_ccn
--       AND b.bcr_type = p_for_bcr
--       AND b.operation != PROIV_NULL);
-- END create_rtg_bom;
-- 23081soln revision: end

/* Procedure to copy routing records. */
PROCEDURE copy_routing(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO routing(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         alt_oper, function_, oper_type, crew_size, ecn, ecndate,
         effbeg, effend, lab_cc, lab_run, lab_su, machines, mach_cc,
         mach_run, mach_su, move, ol_pct, ol_qty, op_cost,
         op_fix_lt, op_var_lt, pacer, qty_or, su_qty, time_study, um,
         useq, wc, linked_comp, vendor, pay_point, zz_rtg_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         ven_loc, machine_num, m_status)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         alt_oper, function_, oper_type, crew_size, ecn, ecndate,
         effbeg, effend, lab_cc, lab_run, lab_su, machines, mach_cc,
         mach_run, mach_su, move, ol_pct, ol_qty, op_cost,
         op_fix_lt, op_var_lt, pacer, qty_or, su_qty, time_study, um,
         useq, wc, linked_comp, vendor, pay_point, zz_rtg_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         ven_loc, machine_num, m_status
    FROM routing
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( g_bom_rtg != 'Y'
       OR  g_as_of_date BETWEEN NVL(effbeg, g_small_date)
              AND NVL(effend, g_big_date) )
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_routing;

/* Procedure to copy rtg_add records. */
PROCEDURE copy_rtg_add(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO rtg_add(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         param_code1, param_code2, param_code3, param_code4, param_code5,
         param_value1, param_value2, param_value3, param_value4, param_value5,
         machine_grp, max_break, um, su_operator, use_max_break,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         param_code1, param_code2, param_code3, param_code4, param_code5,
         param_value1, param_value2, param_value3, param_value4, param_value5,
         machine_grp, max_break, um, su_operator, use_max_break,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_add
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND (g_bom_rtg != 'Y')
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_rtg_add;

/* Procedure to copy rtg_tool records. */
PROCEDURE copy_rtg_tool(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO rtg_tool(
         ccn, bcr_type, item, revision, bcr_alt, operation, tool_seq, rtg_tool,
         qty, rev,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt,
                  'RTG', operation),
         item, revision, bcr_alt, operation, tool_seq, rtg_tool,
         qty, rev,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_tool
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision,
                         bcr_alt, 'RTG', operation);

END copy_rtg_tool;

/* Procedure to copy rtg_text records */
PROCEDURE copy_rtg_text(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO rtg_text(
         ccn, bcr_type, item, revision, bcr_alt, operation, rtg_seq, oper_text,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt,
                  'RTG', operation),
         item, revision, bcr_alt, operation, rtg_seq, oper_text,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_text
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision,
                         bcr_alt, 'RTG', operation);

END copy_rtg_text;

/* Procedure to copy cost_opr records. */
PROCEDURE copy_cost_opr(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO cost_opr(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         opr_cost1, opr_cost2, opr_cost3, opr_cost4, opr_cost5,
         opr_cost6, opr_cost7, opr_cost8, opr_cost9, opr_cost10,
         opr_cost11, opr_cost12, opr_cost13, opr_cost14, opr_cost15,
         opr_cost16, opr_cost17, opr_cost18, opr_cost19, opr_cost20,
         opr_cost21, opr_cost22, opr_cost23, opr_cost24,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         opr_cost1, opr_cost2, opr_cost3, opr_cost4, opr_cost5,
         opr_cost6, opr_cost7, opr_cost8, opr_cost9, opr_cost10,
         opr_cost11, opr_cost12, opr_cost13, opr_cost14, opr_cost15,
         opr_cost16, opr_cost17, opr_cost18, opr_cost19, opr_cost20,
         opr_cost21, opr_cost22, opr_cost23, opr_cost24,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs
    FROM cost_opr
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_cost_opr;

/* Procedure to copy cst_odet */
PROCEDURE copy_cst_odet(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  INSERT
    INTO cst_odet(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM cst_odet
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

END copy_cst_odet;

PROCEDURE p_commit IS

BEGIN

  COMMIT;

  SET TRANSACTION USE ROLLBACK SEGMENT R01;  -- edit if needed

EXCEPTION

  WHEN OTHERS THEN
    COMMIT; -- If I can not get my choice then anything will do

END p_commit;

PROCEDURE main(
  p_ccn         ccn.ccn%TYPE,
  p_from_bcr    bom.bcr_type%TYPE,
  p_as_of_date  VARCHAR2,
  p_bom_rtg     CHAR,
  p_opr         mm_fin.usr_%TYPE)
IS

  v_tgt_bcr       bom.bcr_type%TYPE := 'STD';
  v_src_bcr       bom.bcr_type%TYPE;
  v_tmp_bcr       bom.bcr_type%TYPE;
  v_ffs_error_id  ccn.ffs_error_rollup_id%TYPE;
  v_ftr_error_id  ccn.ftr_error_rollup_id%TYPE;
  v_rowid         ROWID;
  v_err_recs      VARCHAR2(1) := 'N';
  v_no            NUMBER; -- JSC temp

BEGIN

  g_final_step := 'N';
  g_msg        := ' ';
  g_ccn        := p_ccn;
  g_as_of_date := TO_DATE(p_as_of_date, 'MMDDYYYY');
  g_bom_rtg    := p_bom_rtg;
  g_fin_detail := 'N';

  /* Get data from ccn and update fin sequence */
  SELECT ROWID, ffs_error_rollup_id, ftr_error_rollup_id,
         DECODE(net_chg_cost_rollup_active, PROIV_NULL, 'N', 'Y')
    INTO v_rowid, v_ffs_error_id, v_ftr_error_id, g_net_chg
    FROM ccn
   WHERE ccn = p_ccn;

  g_mm_fin_seq := GLOVIA_ODOM.u_nxtval('MMFIN', ' ', p_ccn, ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ',
                                      p_ccn, ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ');

  IF p_from_bcr != 'FTR' THEN
    g_net_chg := 'N';
  END IF;
  IF p_from_bcr = 'STD' THEN
    v_src_bcr  := 'PRV';
    v_tmp_bcr  := 'FTR';
    g_error_id := 999999;
  ELSIF p_from_bcr = 'FTR' THEN
    v_src_bcr  := p_from_bcr;
    v_tmp_bcr  := 'PRV';
    g_error_id := v_ftr_error_id;
  ELSIF p_from_bcr = 'FFS' THEN
    v_src_bcr  := p_from_bcr;
    v_tmp_bcr  := 'PRV';
    g_error_id := v_ffs_error_id;
  END IF;
  g_del_cond := 'N'; -- delete unconditionally

  IF g_net_chg != 'Y' THEN
    -- step 1
    ctcrovu_delete(p_ccn, v_tmp_bcr);
    p_commit;
    -- step 2
    ctcrovu_copy(p_ccn, 'STD', v_tmp_bcr);
    p_commit;
    -- step 3
    ctcrovu_delete(p_ccn, 'STD');
    -- step 4
    ctcrovu_copy(p_ccn, v_src_bcr, 'STD');
    -- 2010-08-27 cr)ishiguro mod-start v1.001
--  CTROFIM.fim_posting(p_ccn, 'STD', v_tmp_bcr, g_mm_fin_seq, 'N', g_error_id, g_fin_detail);
--  CTROFIM.fim_posting(p_ccn, v_tmp_bcr, 'STD', g_mm_fin_seq, 'N', g_error_id, g_fin_detail);
    C_F0404Q.fim_posting(p_ccn, 'STD', v_tmp_bcr, g_mm_fin_seq, 'N',
      g_error_id, g_fin_detail);
    C_F0404Q.fim_posting(p_ccn, v_tmp_bcr, 'STD', g_mm_fin_seq, 'N',
      g_error_id, g_fin_detail);
    -- 2010-08-27 cr)ishiguro mod-end
  ELSE
    /* delete BOM_UP and RTG_BOM for STD because these will be created fresh */
    -- 23081soln revision: start
    -- del_rtg_bom(p_ccn, 'STD');
    -- del_bom_up(p_ccn, 'STD');
    -- 23081soln revision: end
    g_del_cond := 'Y'; -- delete  extra records if any in FTR
    ctcrovu_delete(p_ccn, 'FTR');
    -- 2010-08-27 cr)ishiguro mod-start v1.001
--  CTROFIM.fim_posting(p_ccn, 'FTR', 'STD', g_mm_fin_seq, 'Y', g_error_id, g_fin_detail);
    C_F0404Q.fim_posting(p_ccn, 'FTR', 'STD', g_mm_fin_seq, 'Y', g_error_id,
      g_fin_detail);
    -- 2010-08-27 cr)ishiguro mod-end
    ctcrovu_copy(p_ccn, 'FTR', 'STD');
  END IF;

  DELETE
    FROM q_costh
   WHERE ccn = p_ccn
     AND bcr_type = 'STD';
  DELETE
    FROM q_costru
   WHERE ccn = p_ccn
     AND bcr_type = 'STD'; /* JSC PROBLEM ? */

  BEGIN
    SELECT 'Y'
      INTO v_err_recs
      FROM cost_itm
     WHERE ccn = g_ccn
       AND bcr_type = 'FTR'
       AND ( item_cost_error_at_this_level = g_error_id
         OR  item_cost_error_at_lower_level = g_error_id )
       AND ROWNUM < 2;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_err_recs := 'N';
  END;

  /* update ccn table to indicate results */
  IF v_src_bcr = 'FTR' THEN

    UPDATE ccn
       SET prv_cost_asof_date =
             DECODE(g_net_chg, 'N', std_cost_asof_date, prv_cost_asof_date),
           std_cost_asof_date =
             DECODE(g_net_chg, 'N', ftr_cost_asof_date, std_cost_asof_date),
           ftr_cost_asof_date =
             DECODE(v_err_recs, 'N', NULL, ftr_cost_asof_date),
           ftr_eligible_for_roll_over = PROIV_NULL,
           net_chg_cost_rollup_active = PROIV_NULL
     WHERE ROWID = v_rowId;

  ELSIF v_src_bcr = 'FFS' THEN

    UPDATE ccn
       SET prv_cost_asof_date = std_cost_asof_date,
           std_cost_asof_date = ffs_cost_asof_date,
           ftr_cost_asof_date =
             DECODE(v_err_recs, 'Y', ffs_cost_asof_date, NULL),
           ffs_cost_asof_date = NULL,
           ffs_eligible_for_roll_over = PROIV_NULL,
           ftr_eligible_for_roll_over =
             DECODE(v_err_recs, 'Y', ffs_eligible_for_roll_over, PROIV_NULL),
           ftr_error_rollup_id =
             DECODE(v_err_recs, 'Y', ffs_error_rollup_id, ftr_error_rollup_id),
           net_chg_cost_rollup_active = PROIV_NULL
     WHERE ROWID = v_rowId;

  ELSIF v_src_bcr = 'STD' THEN

    UPDATE ccn
       SET ftr_cost_asof_date = std_cost_asof_date,
           std_cost_asof_date = prv_cost_asof_date,
           prv_cost_asof_date = NULL,
           net_chg_cost_rollup_active = PROIV_NULL
     WHERE ROWID = v_rowId;

  END IF;

  IF g_fin_detail = 'Y' THEN

    INSERT
      INTO mm_fin(
           ccn, mm_fin_seq, application, asof_date, created_date, usr_,
           ccn_tg_seq)
    VALUES (
           p_ccn, g_mm_fin_seq, 'CT', g_as_of_date, SYSDATE, p_opr,
           '06');

  END IF;
  p_commit;

  g_final_step := 'Y';
  -- step 5 if SOURCE was FTR then delete conditionaly
  IF v_src_bcr = 'FTR' THEN
    g_del_cond := 'Y'; -- delete conditionally
  END IF;

  g_net_chg := 'N';
  ctcrovu_delete(p_ccn, v_src_bcr);
  p_commit;

EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    IF g_final_step = 'Y' THEN
      g_msg := glovia.error_code || SQLCODE || glovia.del_bcr_type || v_src_bcr;
      RAISE_APPLICATION_ERROR(-20001, g_msg);
    ELSE
      RAISE;
    END IF;
END main;

PROCEDURE ctcrovu_delete(
  p_ccn      ccn.ccn%TYPE,
  p_del_bcr  bom.bcr_type%TYPE)
IS

BEGIN

  IF g_net_chg = 'N' THEN
    del_cost_itm(p_ccn, p_del_bcr);
  END IF;
  del_cst_idet(p_ccn, p_del_bcr);
  del_bom_hdr(p_ccn, p_del_bcr);
  del_rtg_hdr(p_ccn, p_del_bcr);
  del_bom(p_ccn, p_del_bcr);
  del_bom_ref(p_ccn, p_del_bcr);
  -- 23081soln revision: start
  -- del_bom_up(p_ccn, p_del_bcr);
  -- del_rtg_bom(p_ccn, p_del_bcr);
  -- 23081soln revision: end
  del_routing(p_ccn, p_del_bcr);
  del_rtg_add(p_ccn, p_del_bcr);
  del_rtg_text(p_ccn, p_del_bcr);
  del_rtg_tool(p_ccn, p_del_bcr);
  del_cost_opr(p_ccn, p_del_bcr);
  del_cst_odet(p_ccn, p_del_bcr);
  CTCROV3.del_cc_rate(p_ccn, p_del_bcr);

END ctcrovu_delete;

PROCEDURE ctcrovu_copy(
  p_ccn       ccn.ccn%TYPE,
  p_from_bcr  bom.bcr_type%TYPE,
  p_to_bcr    bom.bcr_type%TYPE)
IS

BEGIN

  IF p_from_bcr = 'FFS' THEN
    ctcrovu_delete(p_ccn, 'FTR');
  END IF;
  copy_cost_itm(p_ccn, p_from_bcr, p_to_bcr);
  copy_cst_idet(p_ccn, p_from_bcr, p_to_bcr);
  copy_bom_hdr(p_ccn, p_from_bcr, p_to_bcr);
  copy_rtg_hdr(p_ccn, p_from_bcr, p_to_bcr);
  CTCROVU.copy_routing(p_ccn, p_from_bcr, p_to_bcr);
  CTCROVU.copy_rtg_add(p_ccn, p_from_bcr, p_to_bcr);
  CTCROVU.copy_rtg_text(p_ccn, p_from_bcr, p_to_bcr);
  CTCROVU.copy_rtg_tool(p_ccn, p_from_bcr, p_to_bcr);
  copy_bom(p_ccn, p_from_bcr, p_to_bcr);
  copy_bom_ref(p_ccn, p_from_bcr, p_to_bcr);
  -- 23081soln revision: start
  -- create_bom_up(p_ccn, p_to_bcr);
  -- create_rtg_bom(p_ccn, p_to_bcr);
  -- 23081soln revision: end
  CTCROVU.copy_cost_opr(p_ccn, p_from_bcr, p_to_bcr);
  CTCROVU.copy_cst_odet(p_ccn, p_from_bcr, p_to_bcr);
  CTCROV3.copy_cc_rate(p_ccn, p_from_bcr, p_to_bcr);

END ctcrovu_copy;

--END CTCROVU;
END C_F0403Q;
/
