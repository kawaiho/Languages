CREATE OR REPLACE PACKAGE GLOVIA.C_B0502Q AS
-- Last Modified by E Reyes 24444soln 01/18/2008 - Exception group maintenance does not work.
-- Last Modified by E Reyes 23448soln 09/04/2007 - MPS is added the MS PO items lead time to the supply item on the PO BOM.
-- Last Modified by E Reyes 22065soln 12/13/2006 - Multiple I Demands are created.
-- Last Modified by E Reyes 22035soln 12/11/2006 - FPO doe not consider date sets.
-- Last Modified by E Reyes 21025soln 11/03/2006 - MRE doesn't consider Issue Size on RP or WO planning.
-- Last Modified by E Reyes 20839soln 07/18/2006
-- Last Modified by E Reyes 9279soln 07/10/2006
--Last modified by J S Cheema on 06/18/2006 for Solution 20485 - Additional Lead Time adjustments
-- Last Modified by E Reyes MRGENU_SO -- May 2006
-- Last Modified by J S Cheema for PRD 1026 ---  Substitutes  -- Feb 2006
-- Last Modified by J S Cheema for PRD 1134 ---  Removal of MRE hierarchy restrictions -- Sept 2005
-- Modified by E Reyes on 08/03/2005 for PRD 1113 and PRD 1106
-- Last modified by E Reyes for 12869soln --- using pick date as required date for bom
-- Last modified by J S Cheema for PRD 32517 ---  netting multiple ML(s) for non-entity items also
/*
********************************************************
                  PACKAGE SPECIFICATION
********************************************************
*/
/*******************************************************************************
  タイプ : パッケージ
  機能   :
  概要   : (MRGENUをカスタマイズ)
  名前   : C_B0502Q
  履歴   :
    2009-12-10  CR)TAKEUCHI  新規作成  V01.001
      ①安全在庫をC_A104Dから取得するように変更
      ②繰返生産で下位に所要を発生させるかどうかは、展開停止フラグで制御させる
      ③購買オーダのデータう抽出する時、実行予算単位の分のみ抽出する

    2010-04-16  CR)TAKEUCHI  修正  V01.002

      ①po_type=仕入先支給品のＰＯは供給データとして加味しない。
      ②c_b101dを廃止しc_x114dに変更
      ③引き当て不可ロケーションを棚単位で判別する
      ④予算単位紐付けをC_B101D->C_X114Dに変更

    2014-05-29  FWEST)KAWASAKI  修正  V02.001

      － マスタLOC別の安全在庫LT対応 (MRP_CYCにマスタLOC 1個を条件とする)

*******************************************************************************/
PROCEDURE MRGENU_CYC( P_CCN           NET_DET.CCN%TYPE
                    , P_MPS_TYPE      NET_DET.MPS_TYPE%TYPE
                    , P_CYCLE         NET_DET.MRP_CYCLE_ID%TYPE
                    , P_PROCESS_ID    S_FCOND.PROCESS_ID%TYPE
                    , P_BASE_DAY      VARCHAR2
                    , P_TOT_PROC      NUMBER
                    , P_PROC_SEQ      NUMBER
                    , P_LANG          CHAR DEFAULT ' '
                    );
  PROCEDURE MRGENU_ITEM;
  PROCEDURE MRGENU_DELETE( DEL_CCN NET_DET.CCN%TYPE
                          ,DEL_MPS_TYPE NET_DET.MPS_TYPE%TYPE
                          ,DEL_CYCLE NET_DET.MRP_CYCLE_ID%TYPE
                         );
  FUNCTION  MRGENU_DUE_DATE  RETURN DATE;
  PROCEDURE MRGENU_MRGENREP ;
  PROCEDURE MRGENU_MRGENREQ ;
  PROCEDURE MRGENU_ADD_NET_DET ;
  PROCEDURE MRGENU_LOC(P_OH_QTY       IN OUT NET_HDR.MRP_NET_ONHAND_QTY%TYPE
                      ,P_NNET_QTY     IN OUT NET_HDR.MRP_NON_NET_ONHAND_QTY%TYPE
                      ,P_COM_QTY      IN OUT NET_HDR.MRP_COM_QTY%TYPE
                      ,P_COST         IN OUT NET_HDR.MRP_UNIT_COST%TYPE
                      ,P_RESV_QTY     IN OUT NET_HDR.MRP_RESV_QTY%TYPE);
  PROCEDURE MRGENU_I_SUPPLY;
  PROCEDURE MRGENU_I_DEMAND;
  PROCEDURE MRGENU_SO;
  PROCEDURE MRGENU_CM;
  PROCEDURE MRGENU_CR(P_FIRM CHAR,P_FCST CHAR);
  PROCEDURE MRGENU_FORECAST;
  PROCEDURE MRGENU_FORDEM;
  PROCEDURE MRGENU_PO;
  PROCEDURE MRGENU_PR;
  PROCEDURE MRGENU_CO;
  PROCEDURE MRGENU_SR;
  PROCEDURE MRGENU_MPS_CPO;
  PROCEDURE MRGENU_PRP;
  PROCEDURE MRGENU_WO;
  PROCEDURE MRGENU_MRPEXC(L_REF VARCHAR2);
  PROCEDURE MRGENU_ADD_HDR_COMP(KEY_HDR VARCHAR2,KEY_ITEM VARCHAR2
                                ,KEY_REV VARCHAR2
                                ,ORDQTY NUMBER,DUEDATE DATE
                               );
  FUNCTION BOM_DUE_DATE(CALSTDATE DATE,LTODAYS NUMBER) RETURN DATE;
  PROCEDURE MRGENU_FPO;
  PROCEDURE MRGENU_RP;
  PROCEDURE MRGENU_CF;
  PROCEDURE MRGENU_XFRD;
  PROCEDURE MRGENU_XFRS;

  PROCEDURE MRP_MPS(P_CCN           NET_DET.CCN%TYPE
                    ,P_MPS_TYPE      NET_DET.MPS_TYPE%TYPE
                    ,P_CYCLE         NET_DET.MRP_CYCLE_ID%TYPE
                    ,P_PROCESS_ID    S_FCOND.PROCESS_ID%TYPE
                    ,P_BASE_DAY      VARCHAR2);


g_buffer VARCHAR2(1000);
END C_B0502Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_B0502Q AS
/*
**************************************************
              START PACKAGE BODY
**************************************************
*/
/*
***************************************************
             DECLARE GLOBAL VARIABLES
***************************************************
*/

  PROCEDURE mrgenu_past_exc;
  PROCEDURE NEXT_DET_SEQ;

  MY_NET_PROC_NO      NUMBER := 1 ;
  MY_TOT_PROC         NUMBER;
  MY_PROC_SEQ         NUMBER;
  MY_FINISHED         NUMBER ;
  MY_LLC_NUM          NUMBER := 0 ;
  MY_START_ITEM       NET_DET.ITEM%TYPE ;
  MY_STOP_ITEM        NET_DET.ITEM%TYPE ;
  MY_FAILED           CHAR(1) ;
  G_JOB_ROWID         ROWID := NULL ;
  G_TIME_FMT          CONSTANT  VARCHAR2(8) := 'HH24MISS' ;

  MY_CCN              CCN.CCN%TYPE;
  MY_MPS_TYPE         NET_DET.MPS_TYPE%TYPE;
  MY_CYCLE            NET_DET.MRP_CYCLE_ID%TYPE;
  MY_LLC_HDR          NET_DET.MRP_LLC_HDR%TYPE;
  MY_LLC              NET_DET.MRP_LLC%TYPE;
  MY_ITEM             NET_DET.ITEM%TYPE;
  MY_REVISION         NET_DET.REVISION%TYPE;
  MY_MAS_LOC          NET_DET.MAS_LOC%TYPE;
  MY_LAST_NET_SEQ     NET_HDR.MRP_LAST_NET_SEQ%TYPE;
  MY_HDR_LAST_SEQ     NET_HDR.MRP_LAST_NET_SEQ%TYPE;
  MY_ON_ORD_QTY       NET_HDR.MRP_REM_ON_ORD_QTY%TYPE;
  MY_PLAN_THRU_DATE   DATE;
  MY_WRKD_TYPE        WRK_CALD.WRKD_TYPE%TYPE;
  MY_DTS_LT           NUMBER;
  MY_COST_METHOD      ITEM_CCN.COST_METHOD%TYPE;
  MY_DEM_FENCE        DATE;
  MY_FOR_DEM          MRP_CYC.MPS_FORECAST_DEMAND%TYPE;
  MY_REQ_QTY          NET_HDR.MRP_REM_REQ_QTY%TYPE;
  MY_PROCESS_ID       S_FCOND.PROCESS_ID%TYPE;
  MY_MODULE           VARCHAR2(3);
  TEMP_TYPE           MRP_CYC.MPS_TYPE%TYPE;
  MY_DATA_FOR_PO      NET_HDR.MRP_DATA_FOR_PROJ_PO%TYPE;
  MY_AS_OF            MRP_CYC.AS_OF_DATE%TYPE;
  MY_BASE_DAY         NUMBER;
  MY_LAST_EXC_SEQ     NET_HDR.MRP_LAST_EXC_SEQ%TYPE;
  MY_MPS_CYCLE        MRP_CYC.MPS_CYCLE%TYPE;
  /* ******* GLOBAL VARIABLES FOR ADDING NET DET ******* */
  MY_NET_SEQ          NET_DET.MRP_NET_SEQ%TYPE;
  MY_DUE_DATE         NET_DET.DUE_DATE%TYPE;
  MY_PQX              NET_DET.PQX%TYPE;
  MY_SOURCE           NET_DET.SOURCE%TYPE;
  MY_REFERENCE        NET_DET.REFERENCE%TYPE;
  MY_REF_LINE         NET_DET.REF_LINE%TYPE;
  MY_MOVE_FLAG        NET_DET.MOVE_FLAG%TYPE;
  MY_ORD_QTY          NET_DET.ORD_QTY%TYPE;
  MY_DOCK_DEL_DATE    NET_DET.DOCK_DEL_DATE%TYPE;
  MY_SCHED_CODE       NET_DET.SCHED_CODE%TYPE;
  MY_RTNG_USED        NET_DET.RTNG_USED%TYPE;
  MY_START_DATE       NET_DET.START_DATE%TYPE;
  MY_WO_ORD_QTY       NET_DET.WO_ORD_QTY%TYPE;
  MY_ASSEM            NET_DET.NEXT_ASSEM%TYPE;
  MY_ASSEM_REVISION   NET_DET.NEXT_ASSEM_REVISION%TYPE;
  GV_RESV_QTY         NUMBER;
  GV_RESV_FLAG        CHAR;
  GV_PEGGED_FLAG      CHAR;
  MY_CREATE_PEG_EXC   CHAR;
  MY_STOCK_UM         UM.UM%TYPE;
  MY_MAT_SUPPLY       CHAR;
  GV_INCLUDE_PRP      CHAR;
  GV_PRP_TYPE         MRP_CYC.PRP_QUEUE_TYPE%TYPE;
  GV_PRP_QUEUE        MRP_CYC.PRP_QUEUE_ID%TYPE;

  GV_FIX_LT           NUMBER;
  GV_VAR_LT           NUMBER;

  -- jni 02/19/2001 - MRD 257
  gv_past_due_exc     MRP_CYC.past_due_exc%TYPE;
  gv_past_due_days    MRP_CYC.past_due_days%TYPE;
  gv_past_due_date    DATE;
  g_cpo_for_incr      MRP_CYC.cpo_for_incr%TYPE := ' ';
  g_extra_pegged_demand_qty       NUMBER := 0;
  --Cheema MRD 772
  g_4_null CONSTANT       VARCHAR2(1) := ' ';

  TYPE char_array      IS TABLE OF VARCHAR2(3) INDEX BY BINARY_INTEGER;
  TYPE qty_array       IS TABLE OF NUMBER      INDEX BY BINARY_INTEGER;


  g_mas_loc_arr     char_array;
  g_mas_loc_s_or_d  char_array;
  g_ord_qty_arr     qty_array;
  g_req_qty_arr     qty_array;
  g_beg_avail_arr   qty_array;
  g_null_qty_arr    qty_array ;

  -- 16034soln start
  g_oh_qty_arr      qty_array ;
  g_nnet_qty_arr    qty_array ;
  g_com_qty_arr     qty_array ;
  g_resv_qty_arr    qty_array ;
  -- 16034soln  end

  -- 16343soln start
  g_mloc_type     char_array;
  g_mloc_arr        char_array;
  g_null_char_arr   char_array ;
  -- 16343soln end

  g_low_date          DATE;
  g_location          NET_DET.location%TYPE;
  g_add_plan          CHAR ;
  g_add_plan_seq      NET_DET.mrp_net_seq%TYPE;
  g_add_plan_date     DATE;
  g_plan_reference    NET_DET.reference%TYPE;
  g_by_entity         CHAR(1);
  g_mas_loc_type      CHAR(1);
  g_cpo_type          CHAR(1):= ' ';
  g_mas_loc_index     PLS_INTEGER ;
  g_wc                NET_DET.WC%TYPE;
  g_seq_len CONSTANT  PLS_INTEGER := 15 ;
  g_aps_dates_sync    CHAR(1) := g_4_null;
  g_safety_stock      ITEM_CCN.safe_qty%TYPE;
  -- MRD 835
  TYPE days_tabtyp            IS TABLE OF NUMBER(3) INDEX BY BINARY_INTEGER;
  TYPE ml_plan_attrib_tabtyp  IS TABLE OF ITMMLCCN%ROWTYPE INDEX BY BINARY_INTEGER ;
  g_ml_attrib_arr             ml_plan_attrib_tabtyp;
  g_ml_attrib_arr_null        ml_plan_attrib_tabtyp;
  g_ml_planning_attributes    CHAR(1);
  g_del_pol_days_arr          days_tabtyp;
  g_ord_pol_days_arr          days_tabtyp;
  g_days_arr_null             days_tabtyp;
  MY_DEL_DAYS                 POLICY.DEL_POL_DAYS%TYPE;
  MY_ORD_DAYS                 POLICY.ORD_POL_DAYS%TYPE;

  -- PRD 1121
  g_max_cpo_qty               itccnadd.max_cpo_qty%TYPE;
  -- PRD 32517
  g_ml_attrib_or_entity       varchar2(1);

  MY_ORDER_DEL_NUM    NET_DET.ORDER_DEL_NUM%TYPE := ' ' ; --prd1113


  -- PRD 1026
  my_due_time             net_det.due_time%TYPE;
  MY_START_TIME           NET_DET.DUE_TIME%TYPE;
  my_dts_lt_in_hrs        item_ccn.dts_lt_in_hrs%TYPE;
  my_fix_lt_in_hrs        item_ccn.dts_lt_in_hrs%TYPE;
  my_prep_lt_in_hrs       item_ccn.dts_lt_in_hrs%TYPE;
  --my_pull_lt_in_hrs       item_ccn.dts_lt_in_hrs%TYPE;
  my_req_lt_in_hrs        item_ccn.dts_lt_in_hrs%TYPE;
  my_safe_lt_in_hrs       item_ccn.dts_lt_in_hrs%TYPE;
  my_sales_lt_in_hrs      item_ccn.dts_lt_in_hrs%TYPE;
  my_ship_prep_lt_in_hrs  item_ccn.dts_lt_in_hrs%TYPE;
  my_var_lt_in_hrs        item_ccn.dts_lt_in_hrs%TYPE;
  my_lt_in_hrs            item_ccn.dts_lt_in_hrs%TYPE;
  g_plan_at_hour          mrp_cyc.plan_at_hour%TYPE;
  g_low_time              CONSTANT  VARCHAR2(8) := '000000'; -- Changed 04/01 from 000000
  my_dock_del_time        net_det.dock_del_time%TYPE;
  g_4_date                DATE := TO_DATE('01011800','mmddyyyy');


  g_sub_demand_qty      NET_DET.ORD_QTY%TYPE;
  g_sub_mov_sup_qty     NET_DET.ORD_QTY%TYPE;
  g_sub_non_mov_sup_qty NET_DET.ORD_QTY%TYPE;


  g_sub_demand_qty_arr        qty_array;
  g_sub_mov_sup_qty_arr       qty_array;
  g_sub_non_mov_sup_qty_arr   qty_array;
  g_demand_customer           net_det.demand_customer%TYPE;
  g_cus_buy_loc               net_det.cus_buy_loc%TYPE;
  g_sub_bom_useq              net_det.sub_bom_useq%TYPE;
  g_net_det_allow_substitute  net_det.allow_substitute%TYPE;
  g_sub_priority_asc          net_det.sub_priority_asc%TYPE;
  g_cyc_substitute            mrp_cyc.cyc_net_substitute%TYPE;
  g_mfg_iom_flag              VARCHAR2(1);
  g_sub_exc_grp               net_det.sub_exc_grp%type;
  g_sub_excl_grp              net_det.sub_excl_grp%type;

  -- PRD 1026

  -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
  g_budget_group              VARCHAR2(10);
  g_netdet_budget_group       VARCHAR2(10);
  -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

  -- 2010/04/16 CR)TAKEUCHI ADD - SATRT V01.002
  c_po_type_mat_supply        po_hdr.po_type%TYPE  := 'V';
  -- 2010/04/16 CR)TAKEUCHI ADD - END   V01.002

  -- 2010/07/07 CR)TAKEUCHI ADD-START
  g_cal_budget_group          VARCHAR2(10)  := ' ';

  g_save_cal_budget_group     VARCHAR2(10)  := ' ';
  g_save_cal_wc               cal_wrkd.wrkd_wc%TYPE := ' ';
  -- 2010/07/07 CR)TAKEUCHI ADD-END

/*
**************************************************
             MAIN PROCEDURE TO OPEN CYCLE AND
              MAKE FURTHER CALLS
**************************************************
*/
-- for debuging only
v_msg_no NUMBER;
g_debug_no NUMBER := 0 ;

PROCEDURE Msg(p_msg VARCHAR2, p_no NUMBER  DEFAULT -1) IS

PRAGMA autonomous_transaction;

BEGIN

   IF p_no = g_debug_no and g_debug_no > 0 THEN -- debug on
   --IF p_no = -1 THEN           -- debug off

   NULL;

      dbms_output.put_line(p_msg);
--        Jm_Debug(p_msg);
   END IF;

   --insert into jsc_msg values ( jsc_seq.nextval,p_msg);

   COMMIT;

END Msg;

-- PRD 1026 New Procedures 1026
FUNCTION Cal_Date(p_ccn           ccn.ccn%TYPE,
                  p_in_date       DATE,
                  p_offset        NUMBER DEFAULT 0,
                  p_wrkd_type     cal_wrkd.wrkd_type%TYPE DEFAULT 'CUR',
                  p_wc cal_wrkd.wrkd_wc%TYPE   DEFAULT ' ')RETURN DATE IS
    l_due_date DATE ;
    l_add_all VARCHAR2(1):= ' ';
    BEGIN
    IF p_offset > 0 THEN
      l_add_all := 'Y';
    END IF;
    U_Cal_Lt(p_ccn, p_wc,p_wrkd_type,p_in_date,my_due_time,l_due_date,my_due_time,p_offset,my_lt_in_hrs,
              0,' ',0,' ',0, ' ', l_add_all,'Y')  ;
    RETURN l_due_date;
END Cal_Date;

-- end PRD 1026
-- MRD 835 New Procedures


-- PRD 1134 new procedure
/* If ( any parent_is_non_entity and( (not_planning_by_ml or(planning_by_ml and no allocation) then
      treat item as non_entity
*/
-- use not_used_item_is_entity for debugging and item_is_entity for performance
function item_is_entity(p_item varchar2,p_revision varchar2) return varchar2 is
  v_ret varchar2(1) := g_4_null;
begin
  begin
    select g_4_null into v_ret
    from bom, itccnadd itm, item_ccn i
    where (bom.ccn = my_ccn)          and   (bom.bcr_type = 'CUR')
      and (bom.comp_item = p_item)    and   (bom.comp_rev = p_revision)
      and (bom.bcr_alt = ' ')         and   (itm.ccn = bom.ccn)
      and (itm.item = bom.item)       and   (itm.revision = bom.revision)
      and (bom.comp_qty != 0)         and   (bom.alt_comp = ' ')
      and (nvl(itm.planning_by_entity,'N') != 'Y')
      and (nvl(bom.effbeg, my_plan_thru_date)  <= my_plan_thru_date)
      and (nvl(bom.effend, my_as_of) >= my_as_of)
      and (i.ccn = bom.ccn)  and (i.item = bom.item)
      and (i.revision = bom.revision) and (nvl(i.prp, g_4_null) != 'Y')
      and (g_ml_planning_attributes != 'Y'
           or( (g_ml_planning_attributes = 'Y')
              and not exists(
                select 'Y' from mrentalc b
                   where b.ccn = bom.ccn and b.item = bom.item and b.revision = bom.revision
                   and b.mrentalc_effbeg_date <= my_as_of))
          )
      and rownum < 2;
  exception
    when no_data_found then
      v_ret := 'Y';
  end;
  return v_ret;
end item_is_entity ;
------------------------- function not used only for debugging
function not_used_item_is_entity(p_item varchar2,p_revision varchar2) return varchar2 is
  v_ret varchar2(1) := 'Y';
  v_dummy varchar2(1);
begin
  msg('in is_item before loop:v_ret:'||v_ret||':',150);
  for i in (
        select bom.ccn,bom.item, bom.revision
        from bom, itccnadd itm, item_ccn i
        where (bom.ccn = my_ccn)          and   (bom.bcr_type = 'CUR')
          and (bom.comp_item = p_item)    and   (bom.comp_rev = p_revision)
          and (bom.bcr_alt = ' ')         and   (itm.ccn = bom.ccn)
          and (itm.item = bom.item)       and   (itm.revision = bom.revision)
          and (bom.comp_qty != 0)         and   (bom.alt_comp = ' ')
          and (nvl(itm.planning_by_entity,'N') != 'Y')
          and (nvl(bom.effbeg, my_plan_thru_date)  <= my_plan_thru_date)
          and (nvl(bom.effend, my_as_of) >= my_as_of)
          and (i.ccn = bom.ccn)
          and (i.item = bom.item) and (i.revision = bom.revision) and (nvl(i.prp, g_4_null) != 'Y'))

   loop
        msg('in loop:item:'||i.item||':rev:'||i.revision||':',150);
        if (g_ml_planning_attributes != 'Y') then
            msg('Not planning by ML so non-entity',150);
              goto before_exit;
        elsif (g_ml_planning_attributes = 'Y') then
          begin
              select 'Y' into v_dummy from mrentalc b
              where b.ccn = i.ccn and b.item = i.item and b.revision = i.revision
                and b.mrentalc_effbeg_date <= my_as_of
                and rownum < 2;
              msg('Found allocation so still entity:'||v_ret||':',150);
                goto still_entity;
           exception
              when no_data_found then
                msg('planning by ML but no allocation found for:item:'||i.item||':'||i.revision||':my as of:'||
                    my_as_of||':  so plan as non-entity',150);
              goto before_exit;
           end;
        end if;
        <<before_exit>>
            v_ret := ' ';
            msg('before exiting loop:v_ret:'||v_ret||':',150);
            exit;
        <<still_entity>>
        msg('Did not exit still entity:'||v_ret||':',150);
   end loop;
   msg('before exiting function:v_ret:'||v_ret||':',150);
  return v_ret;
end not_used_item_is_entity ;




----------------------------- End PRD 1134
-- MRD 835 New Procedures
PROCEDURE set_mas_loc_index(p_mas_loc VARCHAR2)  IS
v_found BOOLEAN := FALSE;
BEGIN
  g_mas_loc_type := g_4_null;
    v_found := FALSE;
    IF g_mas_loc_arr.first IS NOT NULL   and g_ml_attrib_or_entity = 'Y' THEN -- PRD 32517
      FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
      LOOP
          IF g_mas_loc_arr(i) = my_mas_loc THEN
              g_mas_loc_index      := i ;
                v_found := TRUE;
                EXIT;
            END IF;
        END LOOP;
        IF NOT v_found THEN
          RAISE_APPLICATION_ERROR(-20001,'Error MAS LOC not found');
        END IF;
    ELSE
      g_mas_loc_index := 0;
    END IF;

END set_mas_loc_index;

PROCEDURE set_dem_fence(p_mas_loc VARCHAR2) IS
BEGIN
    set_mas_loc_index(p_mas_loc);
    IF my_module = 'MRP' THEN
      my_dem_fence := my_as_of;
  ELSE
      IF g_ml_planning_attributes = 'Y' THEN
          my_dem_fence := my_as_of + g_ml_attrib_arr(g_mas_loc_index).demfence;
      ELSE
          my_dem_fence := my_as_of + g_ml_attrib_arr(0).demfence;
      END IF;
  END IF;
  IF g_ml_attrib_or_entity = 'Y' then  -- PRD 32517
      g_mas_loc_type := g_mas_loc_s_or_d(g_mas_loc_index);
  END IF;

END set_dem_fence;

PROCEDURE use_ml_plan_values(p_src INTEGER) IS
BEGIN
  IF my_module = 'MRP' THEN
        my_dem_fence := my_as_of;
  ELSE
        my_dem_fence := my_as_of + g_ml_attrib_arr(p_src).demfence;
  END IF;
  gv_fix_lt := NVL(g_ml_attrib_arr(p_src).fix_lt,0);
  gv_var_lt := NVL(g_ml_attrib_arr(p_src).var_lt,0);
  -- 20485soln bring stored values into my_ variables for use
  my_dts_lt_in_hrs := g_ml_attrib_arr(p_src).dts_lt_in_hrs;
  my_var_lt_in_hrs := g_ml_attrib_arr(p_src).var_lt_in_hrs;
  -- end 20485soln
  my_dts_lt := g_ml_attrib_arr(p_src).dts_lt + g_ml_attrib_arr(p_src).safe_lt
      + g_ml_attrib_arr(p_src).pull_lt;
  IF TRUNC(my_dts_lt) != my_dts_lt THEN
      my_dts_lt := TRUNC(my_dts_lt) + 1;
  END IF;
  IF my_module != 'MPS' OR g_ml_attrib_arr(p_src).planfence = 0 THEN
      g_add_plan := ' ';
  ELSE
      g_add_plan := 'Y';
      next_det_seq ;
      g_add_plan_seq  := lpad(my_last_net_seq,g_seq_len); -- PRD 32517 bug fix
      g_add_plan_date := my_as_of + g_ml_attrib_arr(p_src).planfence;
      g_plan_reference:= Glovia.plan_fence ;
  END IF;
  g_safety_stock  := g_ml_attrib_arr(p_src).safe_qty;

  my_del_days := g_del_pol_days_arr(p_src);
  my_ord_days := g_ord_pol_days_arr(p_src);
  g_max_cpo_qty   := g_ml_attrib_arr(p_src).max_cpo_qty; --PRD 1121 may not be required
  -- PRD 32517 attribute SPARE not used in build phase
END use_ml_plan_values;

PROCEDURE get_pol_days(p_index INTEGER) IS
BEGIN
  g_del_pol_days_arr(p_index) := 0;
  g_ord_pol_days_arr(p_index) := 0;
  BEGIN
      IF g_ml_attrib_arr(p_index).delpolicy != ' ' THEN
          SELECT del_pol_days INTO g_del_pol_days_arr(p_index)
            FROM POLICY
            WHERE (CCN = my_ccn) AND (POLICY = g_ml_attrib_arr(p_index).delpolicy);
      END IF;
      IF g_ml_attrib_arr(p_index).ordpolicy != ' ' THEN
          SELECT ord_pol_days INTO g_ord_pol_days_arr(p_index)
            FROM POLICY
            WHERE (CCN = my_ccn) AND  (POLICY = g_ml_attrib_arr(p_index).ordpolicy);
      END IF;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
  END;
END get_pol_days;
PROCEDURE exchange_ml_plan_values(p_src INTEGER, p_tgt INTEGER) IS
BEGIN


  g_ml_attrib_arr(p_tgt).CCN          := g_ml_attrib_arr(p_src).CCN;
  g_ml_attrib_arr(p_tgt).ITEM         := g_ml_attrib_arr(p_src).ITEM;
  g_ml_attrib_arr(p_tgt).revision     := g_ml_attrib_arr(p_src).revision;
  g_ml_attrib_arr(p_tgt).ABC          := g_ml_attrib_arr(p_src).ABC;
  g_ml_attrib_arr(p_tgt).delpolicy    := g_ml_attrib_arr(p_src).delpolicy;
  g_ml_attrib_arr(p_tgt).demfence     := g_ml_attrib_arr(p_src).demfence;
  g_ml_attrib_arr(p_tgt).dts_lt       := g_ml_attrib_arr(p_src).dts_lt;
  g_ml_attrib_arr(p_tgt).fingood      := g_ml_attrib_arr(p_src).fingood;
  g_ml_attrib_arr(p_tgt).fix_lt       := g_ml_attrib_arr(p_src).fix_lt;
  g_ml_attrib_arr(p_tgt).make         := g_ml_attrib_arr(p_src).make;
  g_ml_attrib_arr(p_tgt).maxstock     := g_ml_attrib_arr(p_src).maxstock;
  g_ml_attrib_arr(p_tgt).minstock     := g_ml_attrib_arr(p_src).minstock;
  g_ml_attrib_arr(p_tgt).ordpoint     := g_ml_attrib_arr(p_src).ordpoint;
  g_ml_attrib_arr(p_tgt).ordpolicy    := g_ml_attrib_arr(p_src).ordpolicy;
  g_ml_attrib_arr(p_tgt).ordrule      := g_ml_attrib_arr(p_src).ordrule;
  g_ml_attrib_arr(p_tgt).ord_qty      := g_ml_attrib_arr(p_src).ord_qty;
  g_ml_attrib_arr(p_tgt).ord_qty_mult := g_ml_attrib_arr(p_src).ord_qty_mult;
  g_ml_attrib_arr(p_tgt).phantom      := g_ml_attrib_arr(p_src).phantom;
  g_ml_attrib_arr(p_tgt).planfence    := g_ml_attrib_arr(p_src).planfence;
  g_ml_attrib_arr(p_tgt).prep_lt      := g_ml_attrib_arr(p_src).prep_lt;
  g_ml_attrib_arr(p_tgt).pull_lt      := g_ml_attrib_arr(p_src).pull_lt;
  g_ml_attrib_arr(p_tgt).reqr         := g_ml_attrib_arr(p_src).reqr;
  g_ml_attrib_arr(p_tgt).req_lt       := g_ml_attrib_arr(p_src).req_lt;
  g_ml_attrib_arr(p_tgt).safe_lt      := g_ml_attrib_arr(p_src).safe_lt;
  g_ml_attrib_arr(p_tgt).safe_qty     := g_ml_attrib_arr(p_src).safe_qty;
  g_ml_attrib_arr(p_tgt).scrap_pct    := g_ml_attrib_arr(p_src).scrap_pct;
  g_ml_attrib_arr(p_tgt).var_lt       := g_ml_attrib_arr(p_src).var_lt;
  g_ml_attrib_arr(p_tgt).ship_prep_lt := g_ml_attrib_arr(p_src).ship_prep_lt;
  g_ml_attrib_arr(p_tgt).repetitive   := g_ml_attrib_arr(p_src).repetitive;
  g_ml_attrib_arr(p_tgt).cpo_auto_conv_type   := g_ml_attrib_arr(p_src).cpo_auto_conv_type;
  g_ml_attrib_arr(p_tgt).BUYER        := g_ml_attrib_arr(p_src).BUYER;
  g_ml_attrib_arr(p_tgt).vendor       := g_ml_attrib_arr(p_src).vendor;
  g_ml_attrib_arr(p_tgt).pur_loc      := g_ml_attrib_arr(p_src).pur_loc;
  -- still at item_ccn level g_ml_attrib_arr(p_tgt).contract  := g_ml_attrib_arr(p_src).contract;
  g_ml_attrib_arr(p_tgt).ANALYST      := g_ml_attrib_arr(p_src).ANALYST;
  g_del_pol_days_arr(p_tgt)           := g_del_pol_days_arr(p_src) ;
  g_ord_pol_days_arr(p_tgt)           := g_ord_pol_days_arr(p_src) ;
  -- PRD 1121 may not be required
  g_ml_attrib_arr(p_tgt).max_cpo_qty  := g_ml_attrib_arr(p_src).max_cpo_qty;
  g_ml_attrib_arr(p_tgt).spare        := g_ml_attrib_arr(p_src).spare;
  -- 20485soln
  g_ml_attrib_arr(p_tgt).dts_lt_in_hrs        := g_ml_attrib_arr(p_src).dts_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).fix_lt_in_hrs        := g_ml_attrib_arr(p_src).fix_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).prep_lt_in_hrs       := g_ml_attrib_arr(p_src).prep_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).req_lt_in_hrs        := g_ml_attrib_arr(p_src).req_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).safe_lt_in_hrs       := g_ml_attrib_arr(p_src).safe_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).ship_prep_lt_in_hrs  := g_ml_attrib_arr(p_src).ship_prep_lt_in_hrs;
  g_ml_attrib_arr(p_tgt).var_lt_in_hrs        := g_ml_attrib_arr(p_src).var_lt_in_hrs;




END exchange_ml_plan_values;


PROCEDURE NEXT_DET_SEQ  IS
BEGIN
SELECT LPAD(NET_DET_SEQ.NEXTVAL,g_seq_len)  INTO MY_LAST_NET_SEQ FROM DUAL ;
EXCEPTION
        WHEN OTHERS THEN
                    Smp_Package.EXCEPTION_PROCEDURE(Glovia.net_seq || MY_LAST_NET_SEQ || SQLERRM ) ;
END NEXT_DET_SEQ ;

--Cheema MRD 772

PROCEDURE mrgenu_pull IS

   CURSOR rp_pull_cur IS
      SELECT *
      FROM RP_PULL
      WHERE CCN = my_ccn AND commit_qty > issue_qty AND MAS_LOC = my_mas_loc
      AND (ITEM = my_item  ) AND revision = my_revision;
BEGIN
   FOR rp_pull_idx IN rp_pull_cur
   LOOP
      my_item := rp_pull_idx.ITEM;
      my_revision := rp_pull_idx.revision;
      next_det_seq;
      my_pqx := 'P';
      my_move_flag := g_4_null;
      gv_pegged_flag := g_4_null;
      my_ord_qty := rp_pull_idx.commit_qty - rp_pull_idx.issue_qty ;
      my_dock_del_date := rp_pull_idx.due_date;
      my_due_date :=   g_low_date;
      my_due_time :=   g_low_time; --  PRD 1026 Bug fixed 04/27/2006 by Cheema
      my_source := ' PL';
      my_reference := rp_pull_idx.rp_pull_num;
      g_location := rp_pull_idx.dloc;
      g_cpo_type := 'P';
      mrgenu_mrgenrep;
      mrgenu_add_net_det;
      g_cpo_type := ' ';
      g_location := ' ';
      g_cpo_type := ' ';
   END LOOP;
END mrgenu_pull;

FUNCTION get_mas_loc_type RETURN VARCHAR2;

PROCEDURE set_mas_loc_type ;  --16343soln

FUNCTION get_mrentalc_row(p_ccn MRENTALC.CCN%TYPE,p_mas_loc MRENTALC.MAS_LOC%TYPE,
   p_item MRENTALC.ITEM%TYPE,p_revision MRENTALC.revision%TYPE,p_date DATE,p_wc MRENTALC.WC%TYPE,
   p_row OUT MRENTALC%ROWTYPE ) RETURN BOOLEAN ;

-- end MRD 772


PROCEDURE CHECK_LOCK(P_CCN MRP_CYC.CCN%TYPE,P_MPS_TYPE MRP_CYC.MPS_TYPE%TYPE,P_CYCLE MRP_CYC.MRP_CYCLE_ID%TYPE);
PROCEDURE SYNCH_BUILD;


PROCEDURE MRGENU_CYC(
        P_CCN              NET_DET.CCN%TYPE,
        P_MPS_TYPE        NET_DET.MPS_TYPE%TYPE,
        P_CYCLE           NET_DET.MRP_CYCLE_ID%TYPE,
        P_PROCESS_ID      S_FCOND.PROCESS_ID%TYPE,
        P_BASE_DAY        VARCHAR2,
        P_TOT_PROC          NUMBER,
        P_PROC_SEQ         NUMBER,
        P_LANG          CHAR DEFAULT ' '

)
IS
  MY_PLAN_HOR            MRP_CYC.PLAN_HOR%TYPE;
  MY_PLAN_THRU_HORIZON  MRP_CYC.PLAN_THRU_HORIZON%TYPE;

BEGIN

  IF p_tot_proc > 1 THEN
    Glovia.SYSTEM(' ',' ',p_lang);
  END IF;

  GV_PEGGED_FLAG := ' ';
  MY_CCN        := P_CCN;
  MY_MPS_TYPE  := P_MPS_TYPE;
  MY_CYCLE      := P_CYCLE;
  MY_PROCESS_ID := P_PROCESS_ID;
  MY_BASE_DAY   := Glovia_To_Number(P_BASE_DAY);
  MY_TOT_PROC := P_TOT_PROC ;
  MY_PROC_SEQ := P_PROC_SEQ ;

  BEGIN
    SELECT ROWID
          ,START_ITEM
          ,STOP_ITEM
     INTO G_JOB_ROWID
         ,MY_START_ITEM
         ,MY_STOP_ITEM
     FROM MRP_JOB
     WHERE CCN = MY_CCN
      AND  MPS_TYPE = MY_MPS_TYPE
      AND  MRP_CYCLE_ID = MY_CYCLE
      AND  MRP_JITM_PROC_SEQ = MY_PROC_SEQ ;
  EXCEPTION
        WHEN OTHERS THEN
            Smp_Package.EXCEPTION_PROCEDURE(Glovia.mrp_job_fail || SQLERRM );
  END;

  IF MY_MPS_TYPE = ' ' THEN
    MY_MODULE := 'MRP';
    TEMP_TYPE := 'CUR';
    MY_WRKD_TYPE := 'CUR';
  ELSE
    MY_MODULE := 'MPS';
    TEMP_TYPE := MY_MPS_TYPE;
    MY_WRKD_TYPE := MY_MPS_TYPE;
  END IF;

  /*
  ********************************************
        READ THE MRP/MPS CYCLE DETAILS
  ********************************************
  */
  SELECT AS_OF_DATE
        ,PLAN_HOR
        ,PLAN_THRU_HORIZON
        ,MPS_FORECAST_DEMAND
        ,MPS_CYCLE
        ,NVL(PEG_EXC,'N')
        ,NVL(INCLUDE_PRP,'N')
        ,PRP_QUEUE_TYPE
        ,PRP_QUEUE_ID
        ,NVL(past_due_exc,' ')
        ,NVL(past_due_days,0)
        ,NVL(ml_planning_attributes, ' ')
        ,NVL(CPO_FOR_INCR,' ') -- MRD 835
        ,NVL(plan_at_hour,' ')
        ,cyc_net_substitute    -- PRD 1026
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
        ,cyc_user_alpha1
        -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
  INTO MY_AS_OF
      ,MY_PLAN_HOR
      ,MY_PLAN_THRU_HORIZON
      ,MY_FOR_DEM
      ,MY_MPS_CYCLE
      ,MY_CREATE_PEG_EXC
      ,GV_INCLUDE_PRP
      ,GV_PRP_TYPE
      ,GV_PRP_QUEUE
      ,gv_past_due_exc
      ,gv_past_due_days
      ,g_ml_planning_attributes
      ,g_cpo_for_incr
      ,g_plan_at_hour
      ,g_cyc_substitute --PRD 1026
      -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
      ,g_budget_group
      -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
  FROM MRP_CYC
  WHERE (CCN = MY_CCN)
    AND (MPS_TYPE = MY_MPS_TYPE)
    AND (MRP_CYCLE_ID = MY_CYCLE);

  IF MY_PLAN_THRU_HORIZON = 'Y' THEN
     MY_PLAN_THRU_DATE := MY_AS_OF + MY_PLAN_HOR - 1;
  ELSE
     MY_PLAN_THRU_DATE := TO_DATE('10-14-2073','MM-DD-YYYY');
  END IF;

  -- jni 02/19/2001 - mrd 257
  IF gv_past_due_exc = 'Y' THEN
    gv_past_due_date := my_as_of - gv_past_due_days;
    IF gv_past_due_date < TO_DATE(my_base_day + 2378496,'j') THEN
      gv_past_due_date := TO_DATE(my_base_day + 2378496,'j');
    END IF;
  END IF;

  /* **************** CALL PROCEDURE TO PROCESS ITEMS ******** */
  --MRD 772
  SELECT MAS_LOC bulk collect INTO g_mas_loc_arr
  FROM MRP_LOC
  WHERE CCN = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle;

  /* 15349soln start
  FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
  LOOP
     dbms_output.put_line(g_mas_loc_arr(i));
  END LOOP;
  15349soln end */

  g_low_date := TO_DATE(my_base_day + 2378496,'j');

  MRGENU_ITEM;

  SYNCH_BUILD; --NKG synchronize build completion and start netting
  -- 2009/10/22 CR)TAKEUCHI DEL - SATRT V01.001
  --Mrexplu.MREXPLU_MAIN(P_CCN , P_MPS_TYPE , P_CYCLE, P_BASE_DAY ,MY_TOT_PROC, MY_PROC_SEQ, G_JOB_ROWID ) ;
  -- 2009/10/22 CR)TAKEUCHI DEL - END   V01.001
  -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
  C_B0505Q.MREXPLU_MAIN(p_ccn , p_mps_type , p_cycle, p_base_day ,my_tot_proc, my_proc_seq, g_job_rowid ) ;
  -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
  /** CHANGE BY ANIL FOR 10003**/

  DELETE S_FCOND WHERE PROCESS_ID = MY_PROCESS_ID;

  DELETE S_FCONB WHERE PROCESS_ID = MY_PROCESS_ID;

  COMMIT;

  Smp_Package.COMPLETED (G_JOB_ROWID );
EXCEPTION
  WHEN OTHERS THEN
      --Smp_Package.CRASHED(G_JOB_ROWID , SQLERRM );       18130SOLN
      Smp_Package.CRASHED(G_JOB_ROWID , SQLERRM , MY_ITEM , MY_REVISION);
END MRGENU_CYC;

/*
************************************************************
        PROCESS ONE AT A TIME
************************************************************
*/
PROCEDURE MRGENU_ITEM

IS
  MY_ITEM_TYPE          CHAR;
  MY_OH_QTY             NET_HDR.MRP_NET_ONHAND_QTY%TYPE;
  MY_NNET_QTY           NET_HDR.MRP_NON_NET_ONHAND_QTY%TYPE;
  MY_COM_QTY            NET_HDR.MRP_COM_QTY%TYPE;
  MY_RESV_QTY           NET_HDR.MRP_RESV_QTY%TYPE;
  MY_COST               NET_HDR.MRP_UNIT_COST%TYPE;
  -- MRD 835 variables declared as global and new variables
  --MY_DEL_DAYS         POLICY.DEL_POL_DAYS%TYPE;
  --MY_ORD_DAYS         POLICY.ORD_POL_DAYS%TYPE;
  v_1st_ml_found        BOOLEAN;

  -- MRD 772 variables declared as global
  --ADD_PLAN             CHAR;
  --ADD_PLAN_SEQ         NET_HDR.MRP_LAST_NET_SEQ%TYPE;

  /*  **************** CURSOR TO READ ITEMS ************** */
  CURSOR ITEM_CCN_CUR(P_ITEM_TYPE CHAR) IS
  SELECT IT.ITEM
      ,IT.REVISION
      ,ABC
      ,AGC
      ,ANALYST
      ,ATP
      ,AUTOREQ
      ,AUTOWO
      ,STD_COST
      ,BUYER
      ,BUY_UM
      ,COST_METHOD
      ,DELETED
      ,DELPOLICY
      ,DEMFENCE
      ,DIRCOST
      ,DRAWING
      ,DRAW_DATE
      ,DRAW_REV
      ,DRAW_SIZE
      ,DTS_LT
      ,ECN
      ,ECNDATE
      ,EXPENSED
      ,FINGOOD
      ,FIX_LT
      ,FLOORSTOCK
      ,HALT
      ,LATE_REV
      ,LLC
      ,LOCATION
      ,LOTCONTROL
      ,LT_ASOF
      ,MAKE
      ,MASTSCHED
      ,MAXSTOCK
      ,MINSTOCK
      ,NET
      ,OBSOLETE
      ,OBSOLETED
      ,ORDPOINT
      ,ORDPOLICY
      ,ORDRULE
      ,ORD_QTY
      ,ORD_QTY_MULT
      ,PACK_QTY
      ,PHANTOM
      ,PLANFENCE
      ,PLANNED
      ,PREP_LT
      ,PULL_LT
      ,REC_RULE
      ,REPLENISH
      ,REQR
      ,REQ_LT
      ,REVIEWCYC
      ,SAFE_LT
      ,SAFE_QTY
      ,SCRAP_PCT
      ,SELL_UM
      ,SERCONTROL
      ,SHELFLIFE
      ,CONTRACT
      ,SPEC
      ,STD_LOT_SIZE
      ,STOCK_UM
      ,VAR_LT
      ,VENDOR
      ,VPL
      ,MFGENG
      ,MFG_GROUP
      ,SL
      ,SPARE
      ,PRIM_CNTRY
      ,PUR_LOC
      ,STOCK
      ,REC_TOLER
      ,CNV_TOLER
      ,SHIP_PREP_LT
      ,ETAX
      ,STAX
      ,UTAX
      ,IPC
      ,QPC
      ,SALES_LT
      ,UPDATE_SA
      ,VAT
      ,REPETITIVE
      ,AUTO_REP
      ,FIRM_PER_FENCE
      ,CO_FREZ_PRD
      ,CPO_AUTO_CONV_TYPE
      ,TARIFF
      ,ORIGIN_CNTRY
      ,DISPATCH_CNTRY
      ,VCH_TOLER
      ,LOT_LEVEL
      ,FORECAST_CONSUME
      ,PUR_CCN
      ,MAT_SUPPLY
      ,C.PLANNING_BY_ENTITY BY_ENTITY
      ,C.ISSUE_QTY_MULTIPLE
      ,C.ENTITY_MAX_STOCK
      ,c.max_cpo_qty -- PRD 1121
      -- PRD 1026
      ,dts_lt_in_hrs
      ,fix_lt_in_hrs
      ,prep_lt_in_hrs
      ,req_lt_in_hrs
      ,safe_lt_in_hrs
      ,sales_lt_in_hrs -- PRD 1026
      ,ship_prep_lt_in_hrs
      ,var_lt_in_hrs
      ,c.mfg_pick_lt
      ,c.mfg_pick_lt_in_hrs
      ,c.disp_pick_lt
      ,c.disp_pick_lt_in_hrs
    FROM P_MPITEM MP
        ,ITEM_CCN IT
        ,ITCCNADD c
    WHERE  (MP.CCN = MY_CCN)
    AND    (MP.MRP_OR_MPS = P_ITEM_TYPE)
    AND    (IT.CCN = MP.CCN)
    AND    (IT.ITEM = MP.ITEM)
    AND    (IT.REVISION = MP.REVISION)
    AND    (MP.ITEM > MY_START_ITEM )
    AND    (MP.ITEM <=  MY_STOP_ITEM )
    AND   c.CCN = it.CCN
    AND   c.ITEM = it.ITEM
    AND   c.revision = it.revision
  ORDER BY MP.ITEM
          ,MP.REVISION;
  --JSC where clause

  -- PRD 1134
  v_item_is_entity  varchar2(1);

BEGIN

  IF MY_MODULE = 'MRP' THEN
    MY_ITEM_TYPE := 'R';
  ELSE
    MY_ITEM_TYPE := 'S';
  END IF;

  /* *********** OPEN AND LOOP IN ITEMS CURSOR ************** */
  FOR ITI IN ITEM_CCN_CUR(MY_ITEM_TYPE) LOOP

    COMMIT;

    --PRD 1026-2
    g_sub_demand_qty          := 0 ;
    g_sub_mov_sup_qty         := 0 ;
    g_sub_non_mov_sup_qty     := 0 ;
    -- 20485soln store these values in g_ml_attrib_arr(0) also some redundant code here

    my_dts_lt_in_hrs          :=iti.dts_lt_in_hrs;
    my_fix_lt_in_hrs          :=iti.fix_lt_in_hrs;
    my_prep_lt_in_hrs         :=iti.prep_lt_in_hrs;
    --my_pull_lt_in_hrs       :=iti.pull_lt_in_hrs;
    my_req_lt_in_hrs          :=iti.req_lt_in_hrs;
    my_safe_lt_in_hrs         :=iti.safe_lt_in_hrs;
    my_sales_lt_in_hrs        :=iti.sales_lt_in_hrs;
    my_ship_prep_lt_in_hrs    :=iti.ship_prep_lt_in_hrs;
    my_var_lt_in_hrs          :=iti.var_lt_in_hrs;
    -- end 20485soln

    -- end PRD 1026

    --- For debuging only shifted here in PRD 32517
    IF iti.item  like  'ER5-1026-K2' THEN
      g_debug_no := 1002;
    ELSE
      g_debug_no := -100;
    END IF;


    msg('Will debug item:'||iti.item,1003);
    ------ End debuging only
    --- PRD 1134
    v_item_is_entity := g_4_null;

    if iti.by_entity = 'Y' then
      --v_item_is_entity := not_used_item_is_entity(iti.item, iti.revision); -- for debuging
      v_item_is_entity := item_is_entity(iti.item, iti.revision);
    end if;
    msg('Actual entity:'||iti.by_entity||':new entity:'|| v_item_is_entity||':',150);
    iti.by_entity := v_item_is_entity;

    --MRD 835
    v_1st_ml_found := FALSE;

    -- because scope of iti is only within the loop so this code can't be moved to another procedure
    g_ml_attrib_arr                   := g_ml_attrib_arr_null ;
    g_del_pol_days_arr                := g_days_arr_null;
    g_ord_pol_days_arr                := g_days_arr_null;
    g_ml_attrib_arr(0).ABC            := NVL(iti.ABC,g_4_null);
    g_ml_attrib_arr(0).delpolicy      := NVL(iti.delpolicy,g_4_null);
    g_ml_attrib_arr(0).demfence       := NVL(iti.demfence,0);
    g_ml_attrib_arr(0).dts_lt         := NVL(iti.dts_lt,0);
    g_ml_attrib_arr(0).fingood        := NVL(iti.fingood,g_4_null);
    g_ml_attrib_arr(0).fix_lt         := NVL(iti.fix_lt,0);
    g_ml_attrib_arr(0).make           := NVL(iti.make,g_4_null);
    g_ml_attrib_arr(0).maxstock       := NVL(iti.maxstock,0);
    g_ml_attrib_arr(0).minstock       := NVL(iti.minstock,0);
    g_ml_attrib_arr(0).ordpoint       := NVL(iti.ordpoint,0);
    g_ml_attrib_arr(0).ordpolicy      := NVL(iti.ordpolicy,g_4_null);
    g_ml_attrib_arr(0).ordrule        := NVL(iti.ordrule,g_4_null);
    g_ml_attrib_arr(0).ord_qty        := NVL(iti.ord_qty,0);
    IF iti.by_entity = 'Y' THEN -- PRD 32517 it is ok
      g_ml_attrib_arr(0).ord_qty_mult     := NVL(iti.issue_qty_multiple,0);
    ELSE
      g_ml_attrib_arr(0).ord_qty_mult     := NVL(iti.ord_qty_mult,0);
    END IF;
    g_ml_attrib_arr(0).phantom        := NVL(iti.phantom,g_4_null);
    g_ml_attrib_arr(0).planfence      := NVL(iti.planfence,0);
    g_ml_attrib_arr(0).prep_lt        := NVL(iti.prep_lt,0);
    g_ml_attrib_arr(0).pull_lt        := NVL(iti.pull_lt,0);
    g_ml_attrib_arr(0).reqr           := NVL(iti.reqr,g_4_null);
    g_ml_attrib_arr(0).req_lt         := NVL(iti.req_lt,0);
    g_ml_attrib_arr(0).safe_lt        := NVL(iti.safe_lt,0);
    g_ml_attrib_arr(0).safe_qty       := NVL(iti.safe_qty,0);
    g_ml_attrib_arr(0).scrap_pct      := NVL(iti.scrap_pct,0);
    g_ml_attrib_arr(0).var_lt         := NVL(iti.var_lt,0);
    g_ml_attrib_arr(0).ship_prep_lt   := NVL(iti.ship_prep_lt,0);
    g_ml_attrib_arr(0).repetitive     := NVL(iti.repetitive,g_4_null);
    g_ml_attrib_arr(0).cpo_auto_conv_type   := NVL(iti.cpo_auto_conv_type,g_4_null);
    g_ml_attrib_arr(0).BUYER          := NVL(iti.BUYER,g_4_null);
    g_ml_attrib_arr(0).vendor         := NVL(iti.vendor,g_4_null);
    g_ml_attrib_arr(0).pur_loc        := NVL(iti.pur_loc,g_4_null);
    g_ml_attrib_arr(0).contract       := NVL(iti.contract,g_4_null);
    g_ml_attrib_arr(0).ANALYST        := NVL(iti.ANALYST,g_4_null);
    g_ml_attrib_arr(0).max_cpo_qty    := iti.max_cpo_qty; --PRD 1121
    g_ml_attrib_arr(0).spare          := iti.spare; --PRD 32517

    -- 20485soln store in array(0)
    g_ml_attrib_arr(0).dts_lt_in_hrs          :=iti.dts_lt_in_hrs;
    g_ml_attrib_arr(0).fix_lt_in_hrs          :=iti.fix_lt_in_hrs;
    g_ml_attrib_arr(0).prep_lt_in_hrs         :=iti.prep_lt_in_hrs;
    g_ml_attrib_arr(0).req_lt_in_hrs          :=iti.req_lt_in_hrs;
    g_ml_attrib_arr(0).safe_lt_in_hrs         :=iti.safe_lt_in_hrs;
    g_ml_attrib_arr(0).ship_prep_lt_in_hrs    :=iti.ship_prep_lt_in_hrs;
    g_ml_attrib_arr(0).var_lt_in_hrs          :=iti.var_lt_in_hrs;
    -- end 20485soln

    ----- 2014/5/29 y.kawasaki add - start v02.001 ----------------------------------------
    /*************************************************************************************/
    /* ML別の安全在庫LT対応 : 安全在庫LTのみMLレベルを利用 (MRP_CYCにML 1個を条件とする) */
    /*************************************************************************************/
    IF my_module = 'MRP' AND g_mas_loc_arr.COUNT = 1 THEN

      BEGIN

        -- [品目MLマスタ]から安全在庫L/T値を取得
        -- （存在しなかった場合は、[品目マスタ]の安全在庫L/T値がそのまま使用される）
        SELECT NVL(im.safe_lt, 0)
          INTO g_ml_attrib_arr(0).safe_lt
          FROM itmmlccn im
         WHERE im.ccn      = my_ccn
           AND im.mas_loc  = g_mas_loc_arr(1)
           AND im.item     = iti.item
           AND im.revision = iti.revision;

        iti.safe_lt := g_ml_attrib_arr(0).safe_lt;

      EXCEPTION

        -- ITMMLCCNが存在しなかった場合は、何もしない。
        WHEN NO_DATA_FOUND THEN 
          NULL;

      END;

    END IF;
    ----- 2014/5/29 y.kawasaki add - end v02.001 ------------------------------------------

    -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
    IF my_module = 'MRP' AND RTRIM(g_budget_group) IS NOT NULL THEN
      BEGIN
        SELECT safe_qty
        INTO g_ml_attrib_arr(0).safe_qty
        FROM c_a104d
        WHERE ccn = my_ccn
        AND  item = iti.item
        AND  revision = iti.revision
        AND  budget_group = g_budget_group;
        iti.safe_qty := g_ml_attrib_arr(0).safe_qty;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          g_ml_attrib_arr(0).safe_qty := 0;
         iti.safe_qty := g_ml_attrib_arr(0).safe_qty;
      END;
    END IF;
    -- 2009/10/22 CR)TAKEUCHI END - SATRT V01.001

    get_pol_days(0);

    IF g_ml_planning_attributes = 'Y' THEN

      FOR i IN 1..g_mas_loc_arr.COUNT LOOP

        BEGIN
          SELECT CCN
                ,ITEM
                ,revision
                ,MAS_LOC
                ,NVL(ABC,g_4_null)
                ,NVL( delpolicy , g_4_null)
                ,NVL( demfence, 0)
                ,NVL(dts_lt,0)
                ,NVL(fingood,g_4_null)
                ,NVL(fix_lt,0)
                ,NVL(make,g_4_null)
                ,NVL(maxstock,0)
                ,NVL(minstock   ,0)
                ,NVL(ordpoint ,0)
                ,NVL(ordpolicy,g_4_null)
                ,NVL(ordrule,g_4_null)     --PRD 32517 by_entity is ok
                ,NVL(ord_qty ,0)
                ,DECODE(iti.by_entity, ' ', NVL( ord_qty_mult,0),NVL(g_ml_attrib_arr(0).ord_qty_mult,0))
                ,NVL(phantom ,g_4_null)
                ,NVL(planfence,0)
                ,NVL(prep_lt,0)
                ,NVL(pull_lt,0)
                ,NVL(reqr,g_4_null)
                ,NVL(req_lt,0)
                ,NVL(safe_lt,0)
                ,NVL(safe_qty,0)
                ,NVL(scrap_pct,0)
                ,NVL(var_lt,0)
                ,NVL(ship_prep_lt,0)
                ,NVL(repetitive,g_4_null)
                ,NVL(cpo_auto_conv_type,g_4_null)
                ,NVL(BUYER ,g_4_null)
                ,NVL(vendor,g_4_null)
                ,NVL(pur_loc,g_4_null)
                ,NVL(contract,g_4_null)
                ,NVL(ANALYST,g_4_null)
                ,NVL(entity_max_stock,0)  --contract not used later
                ,user_alpha1
                ,user_alpha2
                ,user_alpha3
                ,user_num1
                ,user_num2
                ,user_num3
                ,user_date
                ,user_time
                ,max_cpo_qty  -- PRD 1121
                ,nvl(spare,g_4_null)  -- PRD 32517
                ,dts_lt_in_hrs
                ,fix_lt_in_hrs
                ,prep_lt_in_hrs
                ,req_lt_in_hrs  -- 20485soln
                ,safe_lt_in_hrs
                ,ship_prep_lt_in_hrs
                ,var_lt_in_hrs         -- 20485soln
          -- INTO g_ml_attrib_arr(i)   18334soln
          into  g_ml_attrib_arr(i).CCN
              , g_ml_attrib_arr(i).ITEM
              , g_ml_attrib_arr(i).revision
              ,g_ml_attrib_arr(i).MAS_LOC
              ,g_ml_attrib_arr(i).ABC
              ,g_ml_attrib_arr(i).delpolicy
              ,g_ml_attrib_arr(i).demfence
              ,g_ml_attrib_arr(i).dts_lt
              ,g_ml_attrib_arr(i).fingood
              ,g_ml_attrib_arr(i).fix_lt
              ,g_ml_attrib_arr(i).make
              ,g_ml_attrib_arr(i).maxstock
              ,g_ml_attrib_arr(i).minstock
              ,g_ml_attrib_arr(i).ordpoint
              ,g_ml_attrib_arr(i).ordpolicy
              ,g_ml_attrib_arr(i).ordrule
              ,g_ml_attrib_arr(i).ord_qty
              ,g_ml_attrib_arr(i).ord_qty_mult
              ,g_ml_attrib_arr(i).phantom
              ,g_ml_attrib_arr(i).planfence
              ,g_ml_attrib_arr(i).prep_lt
              ,g_ml_attrib_arr(i).pull_lt
              ,g_ml_attrib_arr(i).reqr
              ,g_ml_attrib_arr(i).req_lt
              ,g_ml_attrib_arr(i).safe_lt
              ,g_ml_attrib_arr(i).safe_qty
              ,g_ml_attrib_arr(i).scrap_pct
              ,g_ml_attrib_arr(i).var_lt
              ,g_ml_attrib_arr(i).ship_prep_lt
              ,g_ml_attrib_arr(i).repetitive
              ,g_ml_attrib_arr(i).cpo_auto_conv_type
              ,g_ml_attrib_arr(i).BUYER
              ,g_ml_attrib_arr(i).vendor
              ,g_ml_attrib_arr(i).pur_loc
              ,g_ml_attrib_arr(i).contract
              ,g_ml_attrib_arr(i).ANALYST
              ,g_ml_attrib_arr(i).entity_max_stock
              ,g_ml_attrib_arr(i).user_alpha1
              ,g_ml_attrib_arr(i).user_alpha2
              ,g_ml_attrib_arr(i).user_alpha3
              ,g_ml_attrib_arr(i).user_num1
              ,g_ml_attrib_arr(i).user_num2
              ,g_ml_attrib_arr(i).user_num3
              ,g_ml_attrib_arr(i).user_date
              ,g_ml_attrib_arr(i).user_time
              ,g_ml_attrib_arr(i).max_cpo_qty
              ,g_ml_attrib_arr(i).spare
              ,g_ml_attrib_arr(i).dts_lt_in_hrs
              ,g_ml_attrib_arr(i).fix_lt_in_hrs -- 20485soln
              ,g_ml_attrib_arr(i).prep_lt_in_hrs
              ,g_ml_attrib_arr(i).req_lt_in_hrs
              ,g_ml_attrib_arr(i).safe_lt_in_hrs
              ,g_ml_attrib_arr(i).ship_prep_lt_in_hrs
              ,g_ml_attrib_arr(i).var_lt_in_hrs   -- 20485soln
            FROM ITMMLCCN
            WHERE CCN = my_ccn
              AND ITEM = iti.ITEM
              AND revision = iti.revision
              AND MAS_LOC = g_mas_loc_arr(i);

          -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
          IF my_module = 'MRP' AND RTRIM(g_budget_group) IS NOT NULL THEN
            BEGIN
              SELECT safe_qty
              INTO g_ml_attrib_arr(i).safe_qty
              FROM c_a104d
              WHERE ccn = my_ccn
              AND  item = iti.item
              AND  revision = iti.revision
              AND  budget_group = g_budget_group;
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                g_ml_attrib_arr(i).safe_qty := 0;
            END;
          END IF;
          -- 2009/10/22 CR)TAKEUCHI END - SATRT V01.001

          get_pol_days(i);

          IF i = 1 THEN
            v_1st_ml_found := TRUE;
          END IF;

        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            g_ml_attrib_arr(i).MAS_LOC := g_mas_loc_arr(i);
            exchange_ml_plan_values(0, i); -- src = 0 , tgt = i
        END;
      END LOOP;

      IF g_mas_loc_arr.COUNT = 1 AND v_1st_ml_found THEN

        exchange_ml_plan_values(1, 0);

        -- store ML values for ccn in iti
        iti.ABC           := g_ml_attrib_arr(0).ABC;
        iti.delpolicy     := g_ml_attrib_arr(0).delpolicy;
        iti.demfence      := g_ml_attrib_arr(0).demfence;
        iti.dts_lt        := g_ml_attrib_arr(0).dts_lt;
        iti.fingood       := g_ml_attrib_arr(0).fingood;
        iti.fix_lt        := g_ml_attrib_arr(0).fix_lt;
        iti.make          := g_ml_attrib_arr(0).make          ;
        iti.maxstock      := g_ml_attrib_arr(0).maxstock        ;
        iti.minstock      := g_ml_attrib_arr(0).minstock        ;
        iti.ordpoint      := g_ml_attrib_arr(0).ordpoint        ;
        iti.ordpolicy     := g_ml_attrib_arr(0).ordpolicy       ;
        iti.ordrule       := g_ml_attrib_arr(0).ordrule       ;
        iti.ord_qty       := g_ml_attrib_arr(0).ord_qty       ;
        iti.ord_qty_mult  := g_ml_attrib_arr(0).ord_qty_mult      ;
        iti.phantom       := g_ml_attrib_arr(0).phantom       ;
        iti.planfence     := g_ml_attrib_arr(0).planfence       ;
        iti.prep_lt       := g_ml_attrib_arr(0).prep_lt       ;
        iti.pull_lt       := g_ml_attrib_arr(0).pull_lt       ;
        iti.reqr          := g_ml_attrib_arr(0).reqr          ;
        iti.req_lt        := g_ml_attrib_arr(0).req_lt        ;
        iti.safe_lt       := g_ml_attrib_arr(0).safe_lt       ;
        iti.safe_qty      := g_ml_attrib_arr(0).safe_qty        ;
        iti.scrap_pct     := g_ml_attrib_arr(0).scrap_pct       ;
        iti.var_lt        := g_ml_attrib_arr(0).var_lt        ;
        iti.ship_prep_lt  := g_ml_attrib_arr(0).ship_prep_lt      ;
        iti.repetitive    := g_ml_attrib_arr(0).repetitive      ;
        iti.cpo_auto_conv_type := g_ml_attrib_arr(0).cpo_auto_conv_type;
        iti.BUYER         := g_ml_attrib_arr(0).BUYER         ;
        iti.vendor        := g_ml_attrib_arr(0).vendor        ;
        iti.pur_loc       := g_ml_attrib_arr(0).pur_loc         ;
        iti.contract      := g_ml_attrib_arr(0).contract        ;
        iti.ANALYST       := g_ml_attrib_arr(0).ANALYST         ;
        iti.max_cpo_qty   := g_ml_attrib_arr(0).max_cpo_qty ; -- PRD 1121
        iti.spare         := g_ml_attrib_arr(0).spare ; -- PRD 32517
      END IF;

    ELSE
      IF iti.by_entity = 'Y' THEN -- PRD 32517 OK
        FOR i IN 1..g_mas_loc_arr.COUNT LOOP
          g_ml_attrib_arr(i).MAS_LOC := g_mas_loc_arr(i);
          exchange_ml_plan_values(0, i); -- src = 0 , tgt = i
          get_pol_days(i);
        END LOOP;
      END IF;
    END IF;

    use_ml_plan_values(0); -- intialize all variables which use plan attributes using ccn values

    --end of MRD 835
    MY_FAILED := Smp_Package.CHECK_ABORTED(MY_CCN,MY_MPS_TYPE, MY_CYCLE) ;
    IF MY_FAILED = 'Y' THEN
      Smp_Package.EXCEPTION_PROCEDURE(Glovia.other_crash ) ; -- abnormal exit
    END IF ;

    /* MRD835 moved to use_ml_plan_values
    if MY_MODULE = 'MRP' then
      MY_DEM_FENCE := MY_AS_OF;
    else
      MY_DEM_FENCE := MY_AS_OF + ITI.DEMFENCE;
    end if;
    */

    MY_STOCK_UM := ITI.STOCK_UM;
    MY_MAT_SUPPLY := NVL(ITI.MAT_SUPPLY,'N');
    /* MRD835 moved to use_ml_plan_values
    GV_FIX_LT := NVL(ITI.FIX_LT,0);
    GV_VAR_LT := NVL(ITI.VAR_LT,0);
    */

    MY_LLC := LPAD(TO_CHAR(ITI.LLC),3,0);
    MY_COST_METHOD := ITI.COST_METHOD;

    IF MY_COST_METHOD = 'CON' THEN
      MY_LLC_HDR := ' ';
      MY_LLC     := ' ';
    ELSE
      MY_LLC_HDR := MY_LLC;
    END IF;

    /* MRD835 moved to use_ml_plan_values
    MY_DTS_LT := ITI.DTS_LT + ITI.SAFE_LT + ITI.PULL_LT;

    if TRUNC(MY_DTS_LT) != MY_DTS_LT then
      MY_DTS_LT := TRUNC(MY_DTS_LT) + 1;
    end if;
    */

    MY_ITEM := ITI.ITEM;
    MY_REVISION := ITI.REVISION;

    /*
    **************************************************
       FOLLOWING LINES TO INITIALISE  THE VARIABLES
        FROM NET_HDR TABLE
    **************************************************
    */
    --JSC start with 0 values.
    MY_HDR_LAST_SEQ := 0;
    MY_ON_ORD_QTY   := 0;
    MY_REQ_QTY      := 0;
    MY_LAST_EXC_SEQ := 0;

    MY_OH_QTY       := 0;
    MY_NNET_QTY     := 0;
    MY_COM_QTY      := 0;
    MY_RESV_QTY     := 0;
    MY_COST         := 0;

    /*
    ********************************************************
        DECIDE WHETHER PLANNING FENCE RECORD IN NET_DET
       IS REQUIRED OR NOT
    ********************************************************
    */
    --MRD 772 variables declared global

    g_by_entity := iti.by_entity ;
    if g_by_entity = 'Y' or g_ml_planning_attributes = 'Y' then -- PRD 32517
      g_ml_attrib_or_entity := 'Y';
    else
      g_ml_attrib_or_entity := g_4_null;
    end if;

    /* MRD835 moved to use_ml_plan_values
    if MY_MODULE != 'MPS' or ITI.PLANFENCE = 0 then
      g_add_plan := ' ';
    else
      g_add_plan := 'Y';
      next_det_seq ;
      g_add_plan_seq    := my_last_net_seq;
      g_add_plan_date := MY_AS_OF + ITI.PLANFENCE;
      g_plan_reference := glovia.plan_fence ;
    end if;
    */

    /*
    **********************************************************
        CALL PROCEDURE TO ACCUMULATE THE DEMANDS AND SUPPLIES
       FOR THE CURRENT ITEM
    **********************************************************
    */

    /* MRD835 moved to use_ml_plan_values
    g_safety_stock := iti.safe_qty;
    */

    -- 16343soln start
    g_mloc_type := g_null_char_arr ;
    g_mloc_arr := g_null_char_arr ;
    set_mas_loc_type ;
    -- 16343soln end

    MRGENU_LOC(MY_OH_QTY,MY_NNET_QTY,MY_COM_QTY,MY_COST,MY_RESV_QTY);


    -- MRD 835 code shifted to within
    IF MY_MODULE = 'MRP' AND MY_MPS_CYCLE != ' ' THEN
        MRGENU_MPS_CPO;
    END IF;
    IF GV_INCLUDE_PRP = 'Y' THEN
            MRGENU_PRP;
    END IF;

    IF MY_COST_METHOD = 'AVG' THEN
        IF MY_OH_QTY > 0 THEN
           MY_COST := ROUND((MY_COST / MY_OH_QTY),4);
        END IF;
    ELSE
       MY_COST := ITI.STD_COST;
    END IF;

    MY_OH_QTY := MY_OH_QTY - MY_NNET_QTY;
    /* ********* SET ORDER AND DELIVERY POLICY DAYS ******** */
    /* MRD835 moved to exchange_plan_values
    MY_DEL_DAYS := 0;
    MY_ORD_DAYS := 0;

    begin
      if ITI.DELPOLICY != ' ' then
        select DEL_POL_DAYS
          into MY_DEL_DAYS
        from POLICY
        where (CCN = MY_CCN)
         and  (POLICY = ITI.DELPOLICY);
      end if;
      if ITI.ORDPOLICY != ' ' then
        select ORD_POL_DAYS into MY_ORD_DAYS
        from POLICY
        where (CCN = MY_CCN)
         and  (POLICY = ITI.ORDPOLICY);
      end if;
    exception
      when NO_DATA_FOUND then null;
    end;
    */

    --JSC reverse UPDATE / INSERT to INSERT / UPDATE

    -- PRD 1026
    IF MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY >= 0 THEN
      MY_REFERENCE := Glovia.beg_avail ;
      g_sub_mov_sup_qty := NVL(g_sub_mov_sup_qty,0) + MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY;-- PRD 1026
    ELSE
      MY_REFERENCE := Glovia.neg_beg;
    END IF;
    -- End PRD 1026

    BEGIN
      -- MRD 772

      --IF g_mas_loc_arr.first IS NOT NULL AND g_by_entity = 'Y' THEN
      IF g_mas_loc_arr.first IS NOT NULL   and g_ml_attrib_or_entity = 'Y' then  -- PRD 32517
      FOR  i IN g_mas_loc_arr.first..g_mas_loc_arr.last LOOP
        begin --PRD 32517
          IF g_beg_avail_arr(i) > 0 THEN -- PRD 1026
            g_sub_mov_sup_qty_arr(i) := g_sub_mov_sup_qty_arr(i) + g_beg_avail_arr(i);
          END IF;

          UPDATE MRENTHDR
            SET  mrp_rem_on_ord_qty     = g_ord_qty_arr(i)
              ,  mrp_rem_req_qty        = g_req_qty_arr(i)
              ,  mrp_beg_net_avail_qty  = g_beg_avail_arr(i)
              ,  mas_loc_type           = g_mas_loc_s_or_d(i) -- new columns
              ,  ABC                    = g_ml_attrib_arr(i).ABC
              ,  delpolicy              = g_ml_attrib_arr(i).delpolicy
              ,  demfence               = g_ml_attrib_arr(i).demfence
              ,  dts_lt                 = g_ml_attrib_arr(i).dts_lt
              ,  fingood                = g_ml_attrib_arr(i).fingood
              ,  fix_lt                 = g_ml_attrib_arr(i).fix_lt
              ,  make                   = g_ml_attrib_arr(i).make
              ,  maxstock               = g_ml_attrib_arr(i).maxstock
              ,  ordpoint               = g_ml_attrib_arr(i).ordpoint
              ,  ordpolicy              = g_ml_attrib_arr(i).ordpolicy
              ,  ord_qty                = g_ml_attrib_arr(i).ord_qty
              ,  ord_qty_mult           = g_ml_attrib_arr(i).ord_qty_mult
              ,  phantom                = g_ml_attrib_arr(i).phantom
              ,  planfence              = g_ml_attrib_arr(i).planfence
              ,  prep_lt                = g_ml_attrib_arr(i).prep_lt
              ,  pull_lt                = g_ml_attrib_arr(i).pull_lt
              ,  req_lt                 = g_ml_attrib_arr(i).req_lt
              ,  safe_lt                = g_ml_attrib_arr(i).safe_lt
              ,  safe_qty               = g_ml_attrib_arr(i).safe_qty
              ,  scrap_pct              = g_ml_attrib_arr(i).scrap_pct
              -- still at item_ccn level contract   = g_ml_attrib_arr(i).contract
              ,  var_lt                 = g_ml_attrib_arr(i).var_lt
              ,  cpo_auto_conv_type     = g_ml_attrib_arr(i).cpo_auto_conv_type
              ,  ordpol_days            = g_ord_pol_days_arr(i)
              ,  delpol_days            = g_del_pol_days_arr(i)
              ,  ANALYST                = g_ml_attrib_arr(i).ANALYST
              ,  mrp_llc                = iti.llc
              ,  entity_max_stock       = g_ml_attrib_arr(i).entity_max_stock
-- 16045soln start
              ,  mrp_net_onhand_qty     = g_oh_qty_arr(i)
              ,  mrp_non_net_onhand_qty = g_nnet_qty_arr(i)
              ,  mrp_com_qty            = g_com_qty_arr(i)
              ,  mrp_resv_qty           = g_resv_qty_arr(i)
-- 16045soln end
              ,  max_cpo_qty            = g_ml_attrib_arr(i).max_cpo_qty --PRD 1121
              ,  spare                  = g_ml_attrib_arr(i).spare --PRD 32517
              ,  mrp_sub_demand_qty     = g_sub_demand_qty_arr(i)  --PRD 1026
              ,  mrp_sub_last_cpo_date  = g_low_date
              ,  mrp_sub_last_cpo_time  = g_low_time
              ,  mrp_sub_mov_sup_qty    = g_sub_mov_sup_qty_arr(i)
              ,  mrp_sub_non_mov_sup_qty = g_sub_non_mov_sup_qty_arr(i)
              ,  mrp_sub_renetting      = ' '  -- end PRD 1026
         WHERE (CCN = my_ccn)
           AND (mps_type = my_mps_type)
           AND (mrp_cycle_id = my_cycle)
           AND (mrp_llc_hdr = '999')
           AND MAS_LOC = g_mas_loc_arr(i)
           AND (ITEM = my_item)
           AND (revision = my_revision);

          IF SQL%NOTFOUND THEN
            INSERT INTO MRENTHDR(CCN,mps_type,mrp_cycle_id,mrp_llc_hdr,MAS_LOC, ITEM ,revision,
              mrp_rem_on_ord_qty,mrp_rem_req_qty,mrp_beg_net_avail_qty,mas_loc_type,
              -- MRD 835 new Columns
              ABC,delpolicy,demfence,dts_lt,fingood,fix_lt,make,maxstock,ordpoint,ordpolicy,ord_qty,
              ord_qty_mult,phantom,planfence,prep_lt,pull_lt,req_lt,safe_lt,safe_qty,scrap_pct,--contract,
              var_lt,cpo_auto_conv_type,delpol_days,ordpol_days,ANALYST,mrp_llc,entity_max_stock,
              mrp_net_onhand_qty,mrp_non_net_onhand_qty,mrp_com_qty,mrp_resv_qty  -- 16045soln
              ,max_cpo_qty --PRD 1121
              ,spare --PRD 32517
              ,mrp_sub_demand_qty,mrp_sub_last_cpo_date,mrp_sub_last_cpo_time --PRD 1026
              ,mrp_sub_mov_sup_qty,mrp_sub_non_mov_sup_qty,mrp_sub_renetting  --PRD 1026
              ,dts_lt_in_hrs,fix_lt_in_hrs,prep_lt_in_hrs,req_lt_in_hrs  -- 20485soln
              ,safe_lt_in_hrs,var_lt_in_hrs) -- end 20485soln
            VALUES(my_ccn,my_mps_type, my_cycle,'999', g_mas_loc_arr(i), my_item,  my_revision,
              g_ord_qty_arr(i),  g_req_qty_arr(i), g_beg_avail_arr(i), g_mas_loc_s_or_d(i),
              -- MRD 835 New Values
              g_ml_attrib_arr(i).ABC,g_ml_attrib_arr(i).delpolicy,g_ml_attrib_arr(i).demfence,
              g_ml_attrib_arr(i).dts_lt,g_ml_attrib_arr(i).fingood,g_ml_attrib_arr(i).fix_lt,
              g_ml_attrib_arr(i).make,g_ml_attrib_arr(i).maxstock,g_ml_attrib_arr(i).ordpoint,
              g_ml_attrib_arr(i).ordpolicy,g_ml_attrib_arr(i).ord_qty,
              g_ml_attrib_arr(i).ord_qty_mult,g_ml_attrib_arr(i).phantom,
              g_ml_attrib_arr(i).planfence,g_ml_attrib_arr(i).prep_lt,g_ml_attrib_arr(i).pull_lt,
              g_ml_attrib_arr(i).req_lt,g_ml_attrib_arr(i).safe_lt,
              g_ml_attrib_arr(i).safe_qty,g_ml_attrib_arr(i).scrap_pct,--g_ml_attrib_arr(i).contract,
              g_ml_attrib_arr(i).var_lt,g_ml_attrib_arr(i).cpo_auto_conv_type,
              g_del_pol_days_arr(i),g_ord_pol_days_arr(i),g_ml_attrib_arr(i).ANALYST,iti.llc,
              g_ml_attrib_arr(i).entity_max_stock,
              g_oh_qty_arr(i),g_nnet_qty_arr(i),g_com_qty_arr(i),g_resv_qty_arr(i) -- 16045soln
              ,g_ml_attrib_arr(i).max_cpo_qty --PRD 1121
              ,g_ml_attrib_arr(i).spare --PRD 32517
              ,g_sub_demand_qty_arr(i),g_low_date,g_low_time-- PRD 1026
              ,g_sub_mov_sup_qty_arr(i),g_sub_non_mov_sup_qty_arr(i),' ' -- PRD 1026
              ,g_ml_attrib_arr(i).dts_lt_in_hrs,g_ml_attrib_arr(i).fix_lt_in_hrs  -- 20485soln
              ,g_ml_attrib_arr(i).prep_lt_in_hrs,g_ml_attrib_arr(i).req_lt_in_hrs
              ,g_ml_attrib_arr(i).safe_lt_in_hrs,g_ml_attrib_arr(i).var_lt_in_hrs) ; -- end 20485soln
          END IF;
        exception -- PRD 32517
          when dup_val_on_index then
            null;
        end;
      END LOOP;
   END IF;
    INSERT INTO NET_HDR
      (CCN,
       MPS_TYPE,
       MRP_CYCLE_ID,
       MRP_LLC_HDR,
       ITEM,
       REVISION,
       MRP_LLC,
       ABC,
       ANALYST,
       MRP_NET_ONHAND_QTY,
       MRP_NON_NET_ONHAND_QTY,
       MRP_COM_QTY,
       MRP_REM_ON_ORD_QTY,
       MRP_REM_REQ_QTY,
       MRP_BEG_NET_AVAIL_QTY,
       MRP_OVERSTOCK_QTY,
       ORD_QTY,
       ORD_QTY_MULT,
       ORDPOINT,
       MINSTOCK,
       MAXSTOCK,
       SAFE_QTY,
       STOCK_UM,
       AUTOREQ,
       AUTOWO,EXPENSED,FINGOOD,PHANTOM,MAKE,MASTSCHED,SPARE,PLANNED,DTS_LT,FIX_LT,PREP_LT,PULL_LT,
     REQ_LT,SAFE_LT,VAR_LT,REVIEWCYC,SCRAP_PCT,DEMFENCE,PLANFENCE,ORDPOLICY,MRP_ORDPOL_DAYS,DELPOLICY,
     MRP_DELPOL_DAYS,MRP_UNIT_COST,MRP_LAST_EXC_SEQ,MRP_LAST_NET_SEQ,MRP_DATA_FOR_PROJ_PO,AUTO_REP,
      STOCK,CONTRACT,CPO_AUTO_CONV_TYPE,COST_METHOD,MRP_RESV_QTY, MRP_JITM_PROC_SEQ,MAT_SUPPLY,
      planning_by_entity ,issue_qty_multiple,entity_max_stock,max_cpo_qty  -- PRD 1121
      ,dts_lt_in_hrs, fix_lt_in_hrs, prep_lt_in_hrs, pull_lt_in_hrs -- PRD 1026 start
      ,req_lt_in_hrs, safe_lt_in_hrs, var_lt_in_hrs
      ,mrp_sub_demand_qty,mrp_sub_last_cpo_date,mrp_sub_last_cpo_time,mrp_sub_mov_sup_qty
      ,mrp_sub_non_mov_sup_qty,mrp_sub_renetting
      ,disp_pick_lt, disp_pick_lt_in_hrs,mfg_pick_lt,mfg_pick_lt_in_hrs) -- PRD 1026 end
    VALUES
      (MY_CCN,
       MY_MPS_TYPE,
       MY_CYCLE,
       MY_LLC_HDR,
       MY_ITEM,
       MY_REVISION,
       MY_LLC,ITI.ABC,
       ITI.ANALYST,
       MY_OH_QTY,
       MY_NNET_QTY,
       MY_COM_QTY,
       MY_ON_ORD_QTY,
       MY_REQ_QTY,
       MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY,
       0,
       ITI.ORD_QTY,
       ITI.ORD_QTY_MULT,
       ITI.ORDPOINT,
       ITI.MINSTOCK,
       ITI.MAXSTOCK,
       ITI.SAFE_QTY,
       ITI.STOCK_UM,
       ITI.AUTOREQ,
       ITI.AUTOWO,
       ITI.EXPENSED,
       ITI.FINGOOD,
       ITI.PHANTOM,
       ITI.MAKE,
       ITI.MASTSCHED,
       ITI.SPARE,
       ITI.PLANNED,
       ITI.DTS_LT,
       ITI.FIX_LT,
       ITI.PREP_LT,
       ITI.PULL_LT,
       ITI.REQ_LT,
       ITI.SAFE_LT,
       ITI.VAR_LT,
       ITI.REVIEWCYC,
       ITI.SCRAP_PCT,
       ITI.DEMFENCE,
       ITI.PLANFENCE,
       ITI.ORDPOLICY,
       g_ord_pol_days_arr(0),
       ITI.DELPOLICY,
       g_del_pol_days_arr(0),
       MY_COST,MY_LAST_EXC_SEQ,
       MY_HDR_LAST_SEQ,
       MY_DATA_FOR_PO,
       ITI.AUTO_REP,
       ITI.STOCK,
       ITI.CONTRACT,
       ITI.CPO_AUTO_CONV_TYPE,
       ITI.COST_METHOD,
       MY_RESV_QTY,
       MY_NET_PROC_NO,
       ITI.MAT_SUPPLY,
       iti.by_entity,
       iti.issue_qty_multiple,
       iti.ENTITY_MAX_STOCK,
       iti.max_cpo_qty, --PRD 1121
       iti.dts_lt_in_hrs,
       iti.fix_lt_in_hrs,
       iti.prep_lt_in_hrs,
       'N', -- PRD 1026 start
        iti.req_lt_in_hrs,
        iti.safe_lt_in_hrs,
        iti.var_lt_in_hrs,
        g_sub_demand_qty,
        g_low_date,
        g_low_time,
        g_sub_mov_sup_qty,
        g_sub_non_mov_sup_qty,
        ' ',
        iti.disp_pick_lt,
        iti.disp_pick_lt_in_hrs,
        iti.mfg_pick_lt,
        iti.mfg_pick_lt_in_hrs); -- PRD 1026

    COMMIT;

    --JSC get next my_net_proc_no
    MY_NET_PROC_NO := MOD(MY_NET_PROC_NO, MY_TOT_PROC) + 1 ;
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      /* ************* UPDATE NET_HDR ************ */
      --JSC
      UPDATE NET_HDR SET
          MRP_LLC                 = MY_LLC,
          MRP_NET_ONHAND_QTY      = MY_OH_QTY,
          MRP_NON_NET_ONHAND_QTY  = MY_NNET_QTY,
          MRP_COM_QTY             = MY_COM_QTY,
          MRP_REM_ON_ORD_QTY      = MRP_REM_ON_ORD_QTY + MY_ON_ORD_QTY,
          MRP_REM_REQ_QTY         = MRP_REM_REQ_QTY + MY_REQ_QTY,
          MRP_BEG_NET_AVAIL_QTY   = MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY -  MY_RESV_QTY,
          MRP_OVERSTOCK_QTY       = 0,
          MRP_ORDPOL_DAYS         = g_ord_pol_days_arr(0),--MRD 835
          MRP_DELPOL_DAYS         = g_del_pol_days_arr(0),
          MRP_UNIT_COST           = MY_COST,
          MRP_LAST_EXC_SEQ        = MRP_LAST_EXC_SEQ + MY_LAST_EXC_SEQ,
          MRP_LAST_NET_SEQ        = MRP_LAST_NET_SEQ + MY_HDR_LAST_SEQ,
          MRP_DATA_FOR_PROJ_PO    = MY_DATA_FOR_PO,
          MRP_RESV_QTY            = MY_RESV_QTY,
          --MRD 835 new columns added. They wouldn't have correct VALUES IF inserted BY mrgenu_add_hdr_comp
          ABC             = iti.ABC,
          delpolicy       = iti.delpolicy,
          demfence        = iti.demfence,
          dts_lt          = iti.dts_lt ,
          fingood         = iti.fingood,
          fix_lt          = iti.fix_lt ,
          make            = iti.make,
          maxstock        = iti.maxstock,
          ordpoint        = iti.ordpoint,
          ordpolicy       = iti.ordpolicy,
          ord_qty         = iti.ord_qty,
          ord_qty_mult      = iti.ord_qty_mult,
          phantom         = iti.phantom,
          planfence       = iti.planfence,
          prep_lt         = iti.prep_lt,
          pull_lt         = iti.pull_lt,
          autoreq         = iti.reqr,
          req_lt          = iti.req_lt,
          safe_lt         = iti.safe_lt,
          safe_qty        = iti.safe_qty,
          scrap_pct       = iti.scrap_pct,
          contract        = iti.contract,
          var_lt          = iti.var_lt,
          cpo_auto_conv_type    = iti.cpo_auto_conv_type,
          max_cpo_qty     = iti.max_cpo_qty, --PRD 1121,
          planning_by_entity = iti.by_entity -- PRD 1134
          ,mrp_sub_demand_qty      = NVL(mrp_sub_demand_qty,0)  -- PRD 1026 start
          ,mrp_sub_mov_sup_qty     = NVL(mrp_sub_mov_sup_qty,0) + g_sub_mov_sup_qty
          ,mrp_sub_non_mov_sup_qty = NVL(mrp_sub_non_mov_sup_qty,0) + g_sub_non_mov_sup_qty
          ,disp_pick_lt            = iti.disp_pick_lt
          ,disp_pick_lt_in_hrs     = iti.disp_pick_lt_in_hrs
          ,mfg_pick_lt             = iti.mfg_pick_lt
          ,mfg_pick_lt_in_hrs      = iti.mfg_pick_lt_in_hrs
       WHERE
       (CCN = MY_CCN) AND
        (MPS_TYPE = MY_MPS_TYPE) AND
        (MRP_CYCLE_ID = MY_CYCLE) AND
       (MRP_LLC_HDR = MY_LLC_HDR) AND
        (ITEM = MY_ITEM) AND
        (REVISION = MY_REVISION);
      COMMIT;
    END ; -- reversal insert / update

    /* ************** INSERT NET_DET FOR BEGINNING AVAILABLE ***** */
    MY_DUE_DATE  := TO_DATE(MY_BASE_DAY + 2378496,'j');
    /*IF MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY >= 0 THEN
      MY_REFERENCE := Glovia.beg_avail ;
    ELSE
      MY_REFERENCE := Glovia.neg_beg;
    END IF;*/ -- PRD 1026 Code shifted

    --IF g_by_entity != 'Y' THEN
    IF g_ml_attrib_or_entity != 'Y' THEN -- PRD 32517
      INSERT INTO NET_DET
             (CCN
             ,MPS_TYPE
             ,MRP_CYCLE_ID
             ,MRP_LLC_HDR
             ,MRP_LLC
             ,ITEM
             ,REVISION
             ,MRP_NET_SEQ
             ,DUE_DATE
             ,PQX
             ,SOURCE
             ,REFERENCE
             ,DUE_ADATE
             ,NET_AVAIL_QTY
             ,MAS_LOC_TYPE
             ,DUE_TIME
             ,ORDER_DATE
             ,ORDER_TIME)
      -- PRD 1026
      VALUES (MY_CCN
             ,MY_MPS_TYPE
             ,MY_CYCLE
             ,'999'
             ,MY_LLC
             ,MY_ITEM
             ,MY_REVISION
             ,LPAD('0', G_SEQ_LEN)
             ,MY_DUE_DATE
             ,'P'
             ,' '
             ,MY_REFERENCE
             ,' '
             ,MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY
             ,G_MAS_LOC_TYPE
             ,G_LOW_TIME
             ,MY_DUE_DATE
             ,G_LOW_TIME) ; -- PRD 1026
      /* ****** IF PLANNING FENCE RECORD REQUIRED THEN INSERT IT ******* */
      -- MRD 835 check if planning fence record is being written for each ML
      IF g_add_plan = 'Y' THEN

        MY_DUE_DATE := MY_AS_OF + ITI.PLANFENCE;
        MY_REFERENCE := Glovia.plan_fence ;

        INSERT INTO NET_DET
          (CCN,
          MPS_TYPE,
          MRP_CYCLE_ID,
          MRP_LLC_HDR,
          MRP_LLC,
          ITEM,
          REVISION,
          MRP_NET_SEQ,
          DUE_DATE,
          PQX,
          SOURCE,
          REFERENCE,
          DUE_ADATE,
          NET_AVAIL_QTY,
          mas_loc_type,
          MAS_LOC,
          due_time,
          order_date,
          order_time -- PRD 1026
        )VALUES(
          MY_CCN,
          MY_MPS_TYPE,
          MY_CYCLE,
          '999',
          MY_LLC,
          MY_ITEM,
          MY_REVISION,
          g_add_plan_seq,
          MY_DUE_DATE,
         'Q',
         'PLN',
          MY_REFERENCE,
          (TO_CHAR(MY_DUE_DATE,'j') - 2378496),
          MY_OH_QTY - ITI.SAFE_QTY - MY_COM_QTY - MY_RESV_QTY,
          g_mas_loc_type,
          MY_MAS_LOC,
          g_low_time,
          my_due_date,
          g_low_time) ; -- PRD 1026
      END IF;
    END IF;

  END LOOP;

END MRGENU_ITEM;
/*
--JSC end of major changes for SMP
**************************************************************
     PROCESS THE CURRENT ITEM AND
      ACCUMULATE DEMANDS AND SUPPLIES IN NET_DET
**************************************************************
*/
--MRD 772 major changes
PROCEDURE MRGENU_LOC(P_OH_QTY             IN OUT NET_HDR.MRP_NET_ONHAND_QTY%TYPE
                    ,P_NNET_QTY           IN OUT NET_HDR.MRP_NON_NET_ONHAND_QTY%TYPE
                    ,P_COM_QTY            IN OUT NET_HDR.MRP_COM_QTY%TYPE
                    ,P_COST               IN OUT NET_HDR.MRP_UNIT_COST%TYPE
                    ,P_RESV_QTY           IN OUT NET_HDR.MRP_RESV_QTY%TYPE )
IS
   v_sum_oh_qty      ITEM_ML.sum_oh_qty%TYPE;
   v_oh_qty          ITEM_ML.sum_oh_qty%TYPE;
   v_sum_nnet_qty    ITEM_ML.sum_oh_qty%TYPE;
   v_sum_com_qty     ITEM_ML.sum_oh_qty%TYPE;
   v_orig_sum_com_qty     ITEM_ML.sum_oh_qty%TYPE;
   v_sum_resv_qty    ITEM_ML.sum_oh_qty%TYPE;
   v_safe_qty        ITEM_ML.sum_oh_qty%TYPE;
   v_avg_cost        ITEM_ML.avg_cost%TYPE;
   v_on_hand         CHAR(1);
   v_beg_avail       ITEM_ML.sum_oh_qty%TYPE;
   v_found           BOOLEAN := FALSE;

   CURSOR ent_cur(p_mas_loc MAS_LOC.MAS_LOC%TYPE)
   IS
    SELECT   b.location
            ,(a.oh_qty - a.com_qty - a.resv_qty - nnet_qty) beg_avail
            ,b.WC
            ,a.oh_qty
            ,a.nnet_qty
      FROM ITEM_LOC a
          ,MRENTITY b
      WHERE a.CCN       = my_ccn
        AND a.ITEM      = my_item
        AND a.revision  = my_revision
        AND a.MAS_LOC   = p_mas_loc
        AND a.location  = b.location
        AND a.MAS_LOC   = b.MAS_LOC
        AND a.CCN       = b.CCN ;

    --PRD 1026
   CURSOR MRP_LOC_CUR IS
    SELECT a.*
          , NVL(b.mfg_iom_flag, ' ') mfg_iom_flag
   FROM MRP_LOC a
      , mlocadd b
   WHERE (a.CCN = MY_CCN AND b.ccn = a.ccn )
     AND (MPS_TYPE = MY_MPS_TYPE)
     AND (MRP_CYCLE_ID = MY_CYCLE)
     AND a.mas_loc = b.mas_loc
   ORDER BY a.MAS_LOC;

BEGIN
   my_due_date  :=   TO_DATE(my_base_day + 2378496,'j');

   FOR LOC_REC IN MRP_LOC_CUR LOOP

      g_mfg_iom_flag := loc_rec.mfg_iom_flag ;
      MY_MAS_LOC := LOC_REC.MAS_LOC;
      -- MRD 835 code shifted to procedure get_mas_loc as same coded used by other procedures
      --g_mas_loc_type := g_4_null;
      --v_found := false;
      --if g_mas_loc_arr.first is not null and g_by_entity = 'Y' then
      --   for i in g_mas_loc_arr.first..g_mas_loc_arr.last
      --   loop
      --      if g_mas_loc_arr(i) = my_mas_loc then
      --         g_mas_loc_index      := i ;
      set_mas_loc_index(my_mas_loc); -- new line
      -- following lines retained but i changed to g_mas_loc_index
      g_ord_qty_arr(g_mas_loc_index)     := 0 ;
      g_req_qty_arr(g_mas_loc_index)     := 0 ;
      g_beg_avail_arr(g_mas_loc_index)   := 0 ;

      --PRD 1026
      g_sub_demand_qty_arr(g_mas_loc_index):= 0 ;
      g_sub_mov_sup_qty_arr(g_mas_loc_index):= 0 ;
      g_sub_non_mov_sup_qty_arr(g_mas_loc_index):= 0 ;
      --PRD 1026

      g_mas_loc_s_or_d(g_mas_loc_index)  := get_mas_loc_type;
      g_mas_loc_type := g_mas_loc_s_or_d(g_mas_loc_index);

      -- 16034soln start
      g_oh_qty_arr(g_mas_loc_index)     := 0 ;
      g_nnet_qty_arr(g_mas_loc_index)   := 0 ;
      g_com_qty_arr(g_mas_loc_index)    := 0 ;
      g_resv_qty_arr(g_mas_loc_index)   := 0 ;
      -- 16034soln end

      --       v_found := true;
      --       exit;
      --    end if;
      -- end loop;
      -- if not v_found then
      --    raise_application_error(-20001,'Error MAS LOC NOT FOUND');
      -- end if;
      --else
      -- g_mas_loc_index := 0;
      -- end if;
      -- MRD 835
      IF g_ml_planning_attributes = 'Y' AND g_mas_loc_arr.COUNT > 1 THEN
          use_ml_plan_values(g_mas_loc_index);
      END IF;
/* ********** ACCESS THE INVENTORY DETAILS FOR THE ITEM ******* */
      IF LOC_REC.MRP_ONHAND = 'Y' THEN

        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
        IF my_module != 'MRP' OR (my_module = 'MRP' AND RTRIM(g_budget_group) IS NULL) THEN
        -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

          BEGIN
            SELECT nvl(sum_oh_qty,0)
                 , nvl(sum_nnet_qty,0)
                 , nvl(sum_com_qty,0)
                 , nvl(sum_resv_qty,0)
                 , nvl(avg_cost,0)
            -- SELECT sum_oh_qty,sum_nnet_qty,sum_com_qty,sum_resv_qty,avg_cost -- Bug Fixed Judy
            INTO v_sum_oh_qty
                ,v_sum_nnet_qty
                ,v_sum_com_qty
                ,v_sum_resv_qty
                ,v_avg_cost
            FROM item_ml
            WHERE (ccn = my_ccn)
              AND (mas_loc = my_mas_loc)
              AND (item = my_item)
              AND (revision = my_revision);
          EXCEPTION
            WHEN NO_DATA_FOUND THEN
               v_sum_oh_qty := 0;
               v_sum_nnet_qty := 0;
               v_sum_com_qty := 0;
               v_sum_resv_qty := 0;
               v_avg_cost := 0;
          END;
          v_orig_sum_com_qty := v_sum_com_qty;
          v_oh_qty := v_sum_oh_qty - v_sum_nnet_qty;

          BEGIN
            SELECT v_sum_com_qty - NVL(SUM(rp_com_qty),0)
            INTO v_sum_com_qty
            FROM item_loc
            WHERE (ccn = my_ccn)
             AND  (item = my_item)
             AND  (revision = my_revision)
             AND  (mas_loc = my_mas_loc);
          EXCEPTION
            WHEN OTHERS THEN
               v_sum_com_qty := 0;
          END;
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
        ELSE
          BEGIN
            SELECT NVL(SUM(a.oh_qty),0)
                  ,NVL(SUM(DECODE(a.nettable,' ',a.oh_qty,0)),0)
                  ,NVL(SUM(a.resv_qty),0)
                  ,NVL(SUM(a.com_qty),0)
                  ,0
              INTO v_sum_oh_qty
                  ,v_sum_nnet_qty
                  ,v_sum_resv_qty
                  ,v_sum_com_qty
                  ,v_avg_cost
            FROM item_det a
            WHERE a.ccn = my_ccn
            AND a.item = my_item
            AND a.revision = my_revision
            AND EXISTS ( SELECT '1'
                         FROM c_x114d b
                         WHERE (b.ccn,b.mas_loc,b.location,b.bin,b.effbeg_date)
                                  IN (SELECT c.ccn
                                            ,c.mas_loc
                                            ,c.location
                                            ,c.bin
                                            ,MAX(c.effbeg_date)
                                       FROM c_x114d c
                                       WHERE c.ccn = a.ccn
                                         AND c.mas_loc = a.mas_loc
                                         AND c.location = a.location
                                         AND c.bin = a.bin
                                         AND c.effbeg_date <= my_as_of
                                       GROUP BY c.ccn
                                               ,c.mas_loc
                                               ,c.location
                                               ,c.bin
                                     )
                            AND b.budget_group  = g_budget_group
                        );
          EXCEPTION
            WHEN OTHERS THEN
              v_sum_oh_qty      := 0;
              v_sum_nnet_qty    := 0;
              v_sum_com_qty     := 0;
              v_sum_resv_qty    := 0;
              v_avg_cost        := 0;
          END;
        END IF;
        -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

         --IF g_by_entity = 'Y' THEN
         if g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
            -- 16034soln start
            g_oh_qty_arr(g_mas_loc_index)     := v_sum_oh_qty - v_sum_nnet_qty ;
            g_nnet_qty_arr(g_mas_loc_index)   := v_sum_nnet_qty ;
            g_com_qty_arr(g_mas_loc_index)    := v_sum_com_qty ;
            g_resv_qty_arr(g_mas_loc_index)   := v_sum_resv_qty ;
            -- 16034soln end
            v_beg_avail := v_sum_oh_qty - v_sum_com_qty - v_sum_resv_qty - v_sum_nnet_qty;

            if g_by_entity = 'Y' then -- PRD 32517
              FOR k IN ent_cur(my_mas_loc) LOOP
                IF k.beg_avail >= 0 THEN
                  my_reference := Glovia.ent_beg;
                ELSE
                  my_reference := Glovia.ent_neg;
                END IF;

                BEGIN
                  INSERT INTO NET_DET
                         (CCN
                         ,MPS_TYPE
                         ,MRP_CYCLE_ID
                         ,MRP_LLC_HDR
                         ,MRP_LLC
                         ,ITEM
                         ,REVISION
                         ,MRP_NET_SEQ
                         ,DUE_DATE
                         ,PQX
                         ,SOURCE
                         ,REFERENCE
                         ,DUE_ADATE
                         ,NET_AVAIL_QTY
                         ,MAS_LOC
                         ,WC
                         ,CPO_AUTO_CONV_TYPE
                         ,LOCATION
                         ,ENT_NET_AVAIL_QTY
                         ,ORD_QTY
                         ,MAS_LOC_TYPE
                         ,DUE_TIME
                         ,ORDER_DATE
                         ,ORDER_TIME)               -- PRD 1026
                  VALUES (MY_CCN
                         ,MY_MPS_TYPE
                         ,MY_CYCLE
                         ,'999'
                         ,MY_LLC
                         ,MY_ITEM
                         ,MY_REVISION
                         ,LPAD('0/' || MY_MAS_LOC || '/' || K.LOCATION, G_SEQ_LEN)
                         ,G_LOW_DATE
                         ,'P'
                         ,' '
                         ,MY_REFERENCE
                         ,' '
                         ,0
                         ,MY_MAS_LOC
                         ,K.WC
                         ,'B'
                         ,K.LOCATION
                         ,K.BEG_AVAIL
                         ,0
                         ,G_MAS_LOC_TYPE
                         ,G_LOW_TIME
                         ,MY_DUE_DATE
                         ,G_LOW_TIME) ; -- PRD 1026
                    v_beg_avail := v_beg_avail - k.beg_avail;
                    v_oh_qty := v_oh_qty - k.oh_qty;
                EXCEPTION
                  WHEN DUP_VAL_ON_INDEX THEN
                    NULL;
                END ;
              END LOOP;
            end if;

            v_beg_avail := v_beg_avail - g_safety_stock;

            IF v_beg_avail >= 0 THEN
               my_reference := Glovia.beg_avail ;
            ELSE
               my_reference := Glovia.neg_beg;
            END IF;


            INSERT INTO NET_DET
                   (CCN
                   ,MPS_TYPE
                   ,MRP_CYCLE_ID
                   ,MRP_LLC_HDR
                   ,MRP_LLC
                   ,ITEM
                   ,REVISION
                   ,MRP_NET_SEQ
                   ,DUE_DATE
                   ,PQX
                   ,SOURCE
                   ,REFERENCE
                   ,DUE_ADATE
                   ,NET_AVAIL_QTY
                   ,MAS_LOC
                   ,CPO_AUTO_CONV_TYPE
                   ,ORD_QTY
                   ,MAS_LOC_TYPE
                   ,ENT_NET_AVAIL_QTY
                   ,DUE_TIME
                   ,ORDER_DATE
                   ,ORDER_TIME)           -- PRD 1026
            VALUES (MY_CCN
                   ,MY_MPS_TYPE
                   ,MY_CYCLE
                   ,'999'
                   ,MY_LLC
                   ,MY_ITEM
                   ,MY_REVISION
                   ,LPAD('0/'||MY_MAS_LOC, G_SEQ_LEN)
                   ,G_LOW_DATE
                   ,'P'
                   ,' '
                   ,MY_REFERENCE
                   ,' '
                   ,V_BEG_AVAIL
                   ,MY_MAS_LOC
                   ,'B'
                   ,0
                   ,G_MAS_LOC_TYPE
                   ,0
                   ,G_LOW_TIME
                   ,MY_DUE_DATE
                   ,G_LOW_TIME) ; -- PRD 1026

            g_beg_avail_arr(g_mas_loc_index) := v_beg_avail ;

            IF g_add_plan = 'Y' THEN
              INSERT INTO NET_DET
                     (CCN
                     ,MPS_TYPE
                     ,MRP_CYCLE_ID
                     ,MRP_LLC_HDR
                     ,MRP_LLC
                     ,ITEM
                     ,REVISION
                     ,MRP_NET_SEQ
                     ,DUE_DATE
                     ,PQX
                     ,SOURCE
                     ,REFERENCE
                     ,DUE_ADATE
                     ,NET_AVAIL_QTY
                     ,CPO_AUTO_CONV_TYPE
                     ,MAS_LOC
                     ,MAS_LOC_TYPE
                     ,ENT_NET_AVAIL_QTY
                     ,DUE_TIME
                     ,ORDER_DATE
                     ,ORDER_TIME)             -- PRD 1026)
              VALUES (MY_CCN
                     ,MY_MPS_TYPE
                     ,MY_CYCLE
                     ,'999'
                     ,MY_LLC
                     ,MY_ITEM
                     ,MY_REVISION
                     ,G_ADD_PLAN_SEQ
                     ,G_ADD_PLAN_DATE
                     ,'Q'
                     ,'PLN'
                     ,G_PLAN_REFERENCE
                     ,(TO_CHAR(MY_DUE_DATE, 'j') - 2378496)
                     ,0
                     ,'I'
                     ,MY_MAS_LOC
                     ,G_MAS_LOC_TYPE
                     ,0
                     ,G_LOW_TIME
                     ,MY_DUE_DATE
                     ,G_LOW_TIME) ; -- PRD 1026
               next_det_seq;
               g_add_plan_seq := my_last_net_seq;

            END IF;

          END IF;
          g_location := ' ';
          P_OH_QTY := P_OH_QTY + v_sum_oh_qty;
          P_NNET_QTY := P_NNET_QTY + v_sum_nnet_qty;
          P_COM_QTY := P_COM_QTY + v_sum_com_qty;
          P_RESV_QTY := P_RESV_QTY + v_sum_resv_qty;
          ---- ELSIF g_by_entity = 'Y' THEN --PRD 32517 most probably not required
        ELSIF g_ml_attrib_or_entity = 'Y' THEN
          v_beg_avail := 0 ;

          INSERT INTO NET_DET
                 (CCN
                 ,MPS_TYPE
                 ,MRP_CYCLE_ID
                 ,MRP_LLC_HDR
                 ,MRP_LLC
                 ,ITEM
                 ,REVISION
                 ,MRP_NET_SEQ
                 ,DUE_DATE
                 ,PQX
                 ,SOURCE
                 ,REFERENCE
                 ,DUE_ADATE
                 ,NET_AVAIL_QTY
                 ,MAS_LOC
                 ,CPO_AUTO_CONV_TYPE
                 ,ORD_QTY
                 ,MAS_LOC_TYPE
                 ,ENT_NET_AVAIL_QTY
                 ,DUE_TIME
                 ,ORDER_DATE
                 ,ORDER_TIME)         -- PRD 1026)
          VALUES (MY_CCN
                 ,MY_MPS_TYPE
                 ,MY_CYCLE
                 ,'999'
                 ,MY_LLC
                 ,MY_ITEM
                 ,MY_REVISION
                 ,LPAD('0/'||MY_MAS_LOC, G_SEQ_LEN)
                 ,G_LOW_DATE
                 ,'P'
                 ,' '
                 ,MY_REFERENCE
                 ,' '
                 ,V_BEG_AVAIL
                 ,MY_MAS_LOC
                 ,'B'
                 ,0
                 ,G_MAS_LOC_TYPE
                 ,0
                 ,G_LOW_TIME
                 ,MY_DUE_DATE
                 ,G_LOW_TIME) ; -- PRD 1026
          g_beg_avail_arr(g_mas_loc_index) := v_beg_avail ;
        END IF;

        IF g_by_entity = 'Y'  THEN --PRD 32517 not sure
          mrgenu_pull;
        END IF;

        IF MY_COST_METHOD = 'AVG' THEN
          P_COST := ROUND((v_sum_oh_qty * v_avg_cost),4);
        END IF;

        MY_SCHED_CODE := ' ';
        MY_RTNG_USED  := ' ';
        MY_START_DATE := NULL;
        MY_WO_ORD_QTY := 0;
        MY_ASSEM      := ' ';
        MY_ASSEM_REVISION := ' ';
        /*
        **********************************************************
           PROCESS DEMANDS AND SUPPLIES BASED ON SELECTED OPTIONS
           FOR CURRENT MASTER LOCATION
        **********************************************************
        */
        IF LOC_REC.MRP_REQ_IDR  = 'Y' THEN
           MRGENU_I_DEMAND;
        END IF;
        IF LOC_REC.REQ_XFR = 'Y' THEN
           MRGENU_XFRD;
        END IF;
        IF LOC_REC.MRP_REQ_SALES = 'Y' THEN
          MRGENU_SO     ;
        END IF;

        IF LOC_REC.REQ_CM = 'Y' THEN
          MRGENU_CM     ;
        END IF;

        IF LOC_REC.REQ_CR_FIRM = 'Y' OR LOC_REC.REQ_CR_FCST = 'Y' THEN
          MRGENU_CR(LOC_REC.REQ_CR_FIRM,LOC_REC.REQ_CR_FCST);
        END IF;

        IF (LOC_REC.MRP_REQ_FORE = 'Y') AND (MY_FOR_DEM != 'Y') THEN
          U_Fcconi.U_FCCONI_MAIN(MY_CCN,MY_MAS_LOC,TEMP_TYPE,MY_ITEM,MY_REVISION,' ',TO_DATE('01011800','MMDDYYYY'), TO_DATE('10142073','MMDDYYYY'),MY_PROCESS_ID);
          MRGENU_FORECAST;
        END IF;

        IF (LOC_REC.MRP_REQ_FORE = 'Y') AND (MY_FOR_DEM = 'Y') THEN
          MRGENU_FORDEM;
        END IF;

        IF LOC_REC.MRP_REPL_PO = 'Y' THEN
          MRGENU_PO;
          MRGENU_PR;
        END IF;

        IF LOC_REC.MRP_REPL_REP = 'Y' THEN
          MRGENU_RP;
        END IF;
        IF LOC_REC.MRP_REPL_WO = 'Y' THEN
           MRGENU_WO;
        END IF;
        IF LOC_REC.REPL_XFR = 'Y' THEN
           MRGENU_XFRS;
        END IF;
        IF LOC_REC.MRP_REPL_CO = 'Y' THEN
           MRGENU_CO;
        END IF;
        IF LOC_REC.MRP_REPL_ISR = 'Y' THEN
           MRGENU_I_SUPPLY;
        END IF;
        IF LOC_REC.REPL_SR_FIRM = 'Y' OR LOC_REC.REPL_SR_FCST = 'Y' THEN
           MRGENU_SR ;
        END IF;
        IF LOC_REC.MRP_REPL_FPO = 'Y' THEN
           MRGENU_FPO;
        END IF;
        IF LOC_REC.CSO_REQ = 'Y' THEN
           MRGENU_CF;
        END IF;
  END LOOP;

END MRGENU_LOC;



/*
***************************************************************
DELETE NET_HDR, CNV_CPO, NET_DET, NET_DET FOR MPS RUN, MRP_EXC
***************************************************************
*/
PROCEDURE MRGENU_DELETE(DEL_CCN NET_DET.CCN%TYPE,DEL_MPS_TYPE NET_DET.MPS_TYPE%TYPE,
                       DEL_CYCLE NET_DET.MRP_CYCLE_ID%TYPE)

IS
BEGIN
/* ****** DELETE NET_HDR ********* */
DELETE NET_HDR WHERE
   (CCN = DEL_CCN)             AND
    (MPS_TYPE = DEL_MPS_TYPE)   AND
    (MRP_CYCLE_ID = DEL_CYCLE);
/* ********** DELETE CNV_CPO ******* */
DELETE CNV_CPO WHERE
   (CCN = DEL_CCN)             AND
    (MPS_TYPE = DEL_MPS_TYPE)   AND
   (MRP_CYCLE_ID = DEL_CYCLE);
/* ********* DELETE NET_DET ********* */
DELETE NET_DET WHERE
    (CCN = DEL_CCN)             AND
   (MPS_TYPE = DEL_MPS_TYPE)   AND
   (MRP_CYCLE_ID = DEL_CYCLE);
/*
*************************************
  DELETE NET_DET FOR MPS RUN AND
  REMOVE CPO DEMANDS FOR MRP ITEMS
*************************************
*/
IF DEL_MPS_TYPE != ' ' THEN
  DELETE NET_DET WHERE
   (CCN = DEL_CCN)             AND
--   (MPS_TYPE ='CPO')        AND   9729soln
    (MPS_TYPE in ('CPO','SPO'))        and
    (MRP_CYCLE_ID = DEL_CYCLE);
END IF;

/* ****** DELETE MRP_EXC ******* */
DELETE MRP_EXC WHERE
    (CCN = DEL_CCN)             AND
   (MPS_TYPE = DEL_MPS_TYPE)   AND
   (MRP_CYCLE_ID = DEL_CYCLE);
/* ****** DELETE PEG_EXC ******* */
DELETE PEG_EXC WHERE
    (CCN = DEL_CCN)             AND
   (MPS_TYPE = DEL_MPS_TYPE)   AND
   (MRP_CYCLE_ID = DEL_CYCLE);

/**************** DELETE MRP_JOB *********************/
DELETE MRP_JOB WHERE
    (CCN = DEL_CCN)             AND
   (MPS_TYPE = DEL_MPS_TYPE)   AND
   (MRP_CYCLE_ID = DEL_CYCLE);

-- MRD 772
DELETE MRENTHDR
WHERE (CCN = del_ccn) AND (mps_type = del_mps_type) AND (mrp_cycle_id = del_cycle);
--MRD 835-122
DELETE PSMRPNET
WHERE (CCN = del_ccn) AND (mps_type = del_mps_type) AND (mrp_cycle_id = del_cycle);
-- PRD 1026
DELETE sub_net
WHERE (ccn = del_ccn) AND (mps_type = del_mps_type) AND (mrp_cycle_id = del_cycle);
DELETE mrsubdet
WHERE (ccn = del_ccn) AND (mps_type = del_mps_type) AND (mrp_cycle_id = del_cycle);
END MRGENU_DELETE;

/*
****************************************
    PROCEDURE TO SET VARIOUS VALUES
     FOR A DEMAND RECORD
****************************************
*/
PROCEDURE MRGENU_MRGENREQ
IS
BEGIN
MY_PQX           := 'Q';
NEXT_DET_SEQ ;
MY_HDR_LAST_SEQ := MY_HDR_LAST_SEQ + 1;
MY_NET_SEQ     := TO_CHAR(MY_LAST_NET_SEQ);
MY_NET_SEQ      := LPAD(MY_NET_SEQ,g_seq_len);
IF NVL(GV_PEGGED_FLAG,'N') != 'Y' THEN
        IF (MY_FOR_DEM = 'Y') AND (MY_SOURCE != 'FOR') AND
                (MY_DUE_DATE >= MY_DEM_FENCE) THEN
                MY_REQ_QTY := MY_REQ_QTY + MY_ORD_QTY;
                --MRD 772
               --IF g_by_entity = 'Y'  THEN
               if g_ml_attrib_or_entity = 'Y' THEN -- PRD 32517
                     g_req_qty_arr(g_mas_loc_index) :=  g_req_qty_arr(g_mas_loc_index) + my_ord_qty;
               END IF;

        END IF;
        -- PRD 1026
        g_sub_demand_qty := g_sub_demand_qty + my_ord_qty;
        if g_ml_attrib_or_entity = 'Y' THEN
          g_sub_demand_qty_arr(g_mas_loc_index) :=  g_req_qty_arr(g_mas_loc_index) + my_ord_qty;
        END IF;

END IF;
END MRGENU_MRGENREQ;

/*
*****************************************
   PROCEDURE TO SET VARIOUS VALUES
   FOR A SUPPLY RECORD
*****************************************
*/
--PROCEDURE MRGENU_MRGENREP
--IS
--BEGIN
--MY_PQX          := 'P';
--NEXT_DET_SEQ ;
--MY_HDR_LAST_SEQ := MY_HDR_LAST_SEQ + 1;
--MY_NET_SEQ     := TO_CHAR(MY_LAST_NET_SEQ);
--MY_NET_SEQ      := LPAD(MY_NET_SEQ,g_seq_len);
--IF (NVL(GV_PEGGED_FLAG,'N') != 'Y') AND MY_MOVE_FLAG = 'Y' THEN
--        MY_ON_ORD_QTY   := MY_ON_ORD_QTY + MY_ORD_QTY;
        --MRD 772
        --IF g_by_entity = 'Y' THEN
--        if g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
--            g_ord_qty_arr(g_mas_loc_index) :=  g_ord_qty_arr(g_mas_loc_index) + my_ord_qty;
--        END IF;

--END IF;
--END MRGENU_MRGENREP;

---------------- PRD 1026 Function rewritten
PROCEDURE MRGENU_MRGENREP
IS
BEGIN
MY_PQX          := 'P';
NEXT_DET_SEQ ;
MY_HDR_LAST_SEQ := MY_HDR_LAST_SEQ + 1;
MY_NET_SEQ     := TO_CHAR(MY_LAST_NET_SEQ);
MY_NET_SEQ      := LPAD(MY_NET_SEQ,g_seq_len);
IF (NVL(GV_PEGGED_FLAG,'N') != 'Y') THEN --PRD 1026
    IF MY_MOVE_FLAG = 'Y' THEN
        MY_ON_ORD_QTY   := MY_ON_ORD_QTY + MY_ORD_QTY;
        g_sub_mov_sup_qty := g_sub_mov_sup_qty + my_ord_qty; -- PRD 1026
        --MRD 772
        --IF g_by_entity = 'Y' THEN
        if g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
            g_ord_qty_arr(g_mas_loc_index) :=  g_ord_qty_arr(g_mas_loc_index) + my_ord_qty;
            g_sub_mov_sup_qty_arr(g_mas_loc_index) := g_sub_mov_sup_qty_arr(g_mas_loc_index) + my_ord_qty ; --PRD1026
        END IF;
    ELSE -- PRD 1026 New Clause
        g_sub_non_mov_sup_qty := g_sub_non_mov_sup_qty + my_ord_qty;
      INSERT INTO sub_net(ccn,mps_type,mrp_cycle_id,item,revision,
          mrp_net_seq,due_date,due_time,
          supply_qty,consume_qty,mas_loc)
      VALUES(my_ccn,my_mps_type,my_cycle,my_item,my_revision,
          my_net_seq,my_due_date,DECODE(g_plan_at_hour,'Y',my_due_time,g_low_time),
          my_ord_qty,0 ,my_mas_loc);
        IF g_by_entity = 'Y' THEN
            g_sub_non_mov_sup_qty_arr(g_mas_loc_index) :=
                    g_sub_non_mov_sup_qty_arr(g_mas_loc_index) + my_ord_qty ;
        END IF;
    END IF;


END IF;
END MRGENU_MRGENREP;

/*
***********************************************
    FUNCTION TO GET DUE DATE
    FROM DOCK DEL DATE BASED ON LEAD TIMES
***********************************************
*/
FUNCTION  MRGENU_DUE_DATE RETURN DATE
IS
  TEMP_DATE      NET_DET.DUE_DATE%TYPE;

  v_cal_wc                    cal_wrkd.wrkd_wc%TYPE := ' ';

BEGIN
  IF (MY_DOCK_DEL_DATE < TO_DATE('01021800','MMDDYYYY')) OR
     (MY_DOCK_DEL_DATE > TO_DATE('10132073','MMDDYYYY')) THEN
    RETURN(MY_DOCK_DEL_DATE);
  END IF;

  my_lt_in_hrs := my_dts_lt_in_hrs; -- PRD 1026

  -- 2010/07/07 CR)TAKEUCHI DEL-START
  --TEMP_DATE := Cal_Date(MY_CCN,MY_DOCK_DEL_DATE,MY_DTS_LT,MY_WRKD_TYPE);
  -- 2010/07/07 CR)TAKEUCHI DEL-END

  -- 2010/07/07 CR)TAKEUCHI ADD-START
  IF TRIM(g_cal_budget_group) IS NULL THEN
    TEMP_DATE := Cal_Date(MY_CCN,MY_DOCK_DEL_DATE,MY_DTS_LT,MY_WRKD_TYPE);
  ELSE
    -- 前回の予算単位と同じ場合は、退避してある、ＷＣを取得する。
    IF g_save_cal_budget_group = g_cal_budget_group THEN
      v_cal_wc := g_save_cal_wc;
    ELSE
      -- 予算単位毎のカレンダーＷＣ取得
      BEGIN
        SELECT cyc_user_alpha3
        INTO v_cal_wc
        FROM mrp_cyc
        WHERE cyc_user_alpha1 = g_cal_budget_group;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          v_cal_wc := ' ';
        WHEN TOO_MANY_ROWS THEN
          v_cal_wc := ' ';
      END;
      g_save_cal_budget_group := g_cal_budget_group;
      g_save_cal_wc := v_cal_wc;
    END IF;
    TEMP_DATE := Cal_Date(MY_CCN,MY_DOCK_DEL_DATE,MY_DTS_LT,MY_WRKD_TYPE, v_cal_wc);
  END IF;
  -- 2010/07/07 CR)TAKEUCHI ADD-END

  RETURN(TEMP_DATE);
END MRGENU_DUE_DATE;

/*
*************************************************
 PROCEDURE TO INSERT A ROW IN THE NET_DET TABLE
*************************************************
*/
PROCEDURE MRGENU_ADD_NET_DET
IS
BEGIN
IF (TO_CHAR(MY_DUE_DATE,'j') - 2378496)  > 99999   THEN
    MY_DUE_DATE := TO_DATE(MY_BASE_DAY + 2378496,'j');
END IF ;
IF MY_ORD_QTY != 0 THEN

  INSERT INTO NET_DET
         (CCN
         ,MPS_TYPE
         ,MRP_CYCLE_ID
         ,MRP_LLC_HDR
         ,MRP_LLC
         ,ITEM
         ,REVISION
         ,MRP_NET_SEQ
         ,DUE_DATE
         ,PQX
         ,SOURCE
         ,REFERENCE
         ,REF_LINE
         ,MAS_LOC
         ,MOVE_FLAG
         ,ORD_QTY
         ,DOCK_DEL_DATE
         ,DUE_ADATE
         ,SCHED_CODE
         ,RTNG_USED
         ,START_DATE
         ,WO_ORD_QTY
         ,NEXT_ASSEM
         ,NEXT_ASSEM_REVISION
         ,PEGGED
         ,WC
         ,APS_DATES_SYNC
         ,MAS_LOC_TYPE
         ,LOCATION
         ,ENT_NET_AVAIL_QTY
         ,ORDER_DEL_NUM-- MRD 772
         ,DUE_TIME
         ,ORDER_DATE
         ,ORDER_TIME
         ,DOCK_DEL_TIME
         ,ALLOW_SUBSTITUTE
         ,CUS_BUY_LOC -- PRD 1026
         ,DEMAND_CUSTOMER
         ,SUB_BOM_USEQ
         ,SUB_PRIORITY_ASC
         ,SUB_EXCL_GRP
         ,SUB_EXC_GRP
         -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
         ,user_alpha1
         -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
         )
   -- PRD 1026
  VALUES (MY_CCN
         ,MY_MPS_TYPE
         ,MY_CYCLE
         ,'999'
         ,MY_LLC
         ,MY_ITEM
         ,MY_REVISION
         ,MY_NET_SEQ
         ,MY_DUE_DATE
         ,MY_PQX
         ,MY_SOURCE
         ,MY_REFERENCE
         ,MY_REF_LINE
         ,MY_MAS_LOC
         ,MY_MOVE_FLAG
         ,MY_ORD_QTY
         ,MY_DOCK_DEL_DATE
         ,(TO_CHAR(MY_DUE_DATE, 'j') - 2378496)
         ,MY_SCHED_CODE
         ,MY_RTNG_USED
         ,MY_START_DATE
         ,MY_WO_ORD_QTY
         ,MY_ASSEM
         ,MY_ASSEM_REVISION
         ,GV_PEGGED_FLAG
         ,DECODE(G_BY_ENTITY, 'Y', G_WC, G_4_NULL)
         ,G_APS_DATES_SYNC
         ,DECODE(G_ML_ATTRIB_OR_ENTITY, 'Y', G_MAS_LOC_TYPE, G_4_NULL)
         ,--PRD 32517
          DECODE(G_BY_ENTITY, 'Y', G_LOCATION, G_4_NULL)
         ,0
         ,NVL(MY_ORDER_DEL_NUM, ' ')
         ,DECODE(G_PLAN_AT_HOUR, 'Y', NVL(MY_DUE_TIME, G_LOW_TIME)
         ,G_LOW_TIME)
         ,MY_DUE_DATE
         ,MY_DUE_TIME
         ,-- PRD 1026 start
          DECODE(G_PLAN_AT_HOUR, 'Y', MY_DOCK_DEL_TIME, G_LOW_TIME)
         ,G_NET_DET_ALLOW_SUBSTITUTE
         ,G_CUS_BUY_LOC
         ,G_DEMAND_CUSTOMER
         ,G_SUB_BOM_USEQ
         ,G_SUB_PRIORITY_ASC
         ,G_SUB_EXCL_GRP
         ,G_SUB_EXC_GRP
         -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
         ,g_netdet_budget_group
         -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

         ) ; -- PRD 1026 end


END IF;
GV_PEGGED_FLAG := ' ';
MY_ORDER_DEL_NUM := ' ';  --prd1113
-- PRD 1026
my_due_time         := g_4_null;
my_dock_del_time    := g_4_null;
g_sub_bom_useq      := g_4_null;
g_sub_excl_grp      := g_4_null;
-- g_sub_exc_grp       := g_4_null;   20839soln

END MRGENU_ADD_NET_DET;

/*
*******************************************
   PROCESS INVENTORY SUPPLY RECORDS
*******************************************
*/
PROCEDURE MRGENU_I_SUPPLY IS
CURSOR I_SUPPLY_CUR IS SELECT ISUP_QTY,ISUP_REC_QTY,ISUP_UM_SCALAR,
                              ISUP_DUE_DATE,ISUP_REF,ISUP_TYPE
    FROM I_SUPPLY
    WHERE
   (CCN    = MY_CCN)                   AND
   (MAS_LOC  = MY_MAS_LOC)             AND
   (ITEM   = MY_ITEM)                  AND
   (REVISION = MY_REVISION)            AND
   ((ISUP_QTY - ISUP_REC_QTY > 0))     AND
   (ISUP_DUE_DATE <= MY_PLAN_THRU_DATE)
    ORDER BY ISUP_TYPE,ISUP_REF,ISUP_DUE_DATE
   ;
BEGIN
   FOR I IN I_SUPPLY_CUR
   LOOP
      MY_ORD_QTY   := ROUND((I.ISUP_QTY - I.ISUP_REC_QTY) * I.ISUP_UM_SCALAR,4);
      MY_DOCK_DEL_DATE  := I.ISUP_DUE_DATE;
      MY_DUE_DATE       := MRGENU_DUE_DATE;
      MY_SOURCE         := 'SUP';
      MY_REFERENCE      := I.ISUP_REF;
      MY_REF_LINE       := ' ';
      MY_MOVE_FLAG      := 'Y';
      MRGENU_MRGENREP;
      IF MY_COST_METHOD  = 'CON' THEN
         MY_ON_ORD_QTY     := MY_ON_ORD_QTY - MY_ORD_QTY;
         --MRD 772
         --IF g_by_entity = 'Y' THEN
         if g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
            g_ord_qty_arr(g_mas_loc_index) :=  g_ord_qty_arr(g_mas_loc_index) - my_ord_qty;
         END IF;
      END IF;
      MRGENU_ADD_NET_DET;
      IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
         mrgenu_past_exc;
      END IF;
   END LOOP;
END MRGENU_I_SUPPLY;

/*
*********************************************
PROCESS INVENTORY DEMNAD RECORDS
*********************************************
*/


PROCEDURE MRGENU_I_DEMAND IS

 v_date_set VARCHAR2(1); -- PRD 1026
CURSOR I_DEMAND_CUR (p_date_set VARCHAR default ' ') IS
    SELECT i.IDEM_QTY,i.IDEM_ISS_QTY,i.IDEM_UM_SCALAR,
    NVL(DECODE(p_date_set,'1',i.idem_due_date, '2',a.plan_due_date,'3',a.firm_due_date,
        '4',a.prom_due_date,i.idem_due_date),i.idem_due_date) idem_due_date,
        NVL(DECODE(p_date_set,'1',i.idem_due_time, '2',a.plan_due_time,'3',a.firm_due_time,
        '4',a.prom_due_time,i.idem_due_time),i.idem_due_time) idem_due_time,
      i.IDEM_REF,i.IDEM_TYPE,i.PSI_REQ -- MRD 835-122
      ,DECODE(NVL(hdr.sub_method,' '),' ',' ','Y') allow_substitute , hdr.subpr_asc, hdr.sub_excl_grp --PRD 1026
   FROM I_DEMAND i, idemadd a, idem_hdr hdr -- PRD 1026 hdr
   WHERE
   (hdr.ccn = my_ccn )              AND (hdr.mas_loc = my_mas_loc )     AND
   (hdr.item    = my_item )         AND (hdr.revision = my_revision )   AND
   (hdr.ccn = i.ccn )               AND (hdr.mas_loc = i.mas_loc )      AND
   (hdr.idem_type = i.idem_type)    AND (hdr.idem_ref = i.idem_ref )    AND
   (hdr.item    = i.item )          AND (hdr.revision = i.revision )    AND
   (a.ccn(+) = i.ccn )                 AND (a.mas_loc(+) = i.mas_loc )        AND
   (a.item(+) = i.item)               AND (a.revision(+) = i.revision)       AND
   (a.idem_type(+) = i.idem_type)      AND (a.idem_ref(+) = i.idem_ref )      AND
   (a.idem_seq(+)   = i.idem_seq )     AND

   ((i.IDEM_QTY - i.IDEM_ISS_QTY > 0))    AND
   (NVL(DECODE(p_date_set,'1',i.idem_due_date, '2',a.plan_due_date,'3',a.firm_due_date,'4',a.prom_due_date,
      i.idem_due_date),i.idem_due_date)  <= MY_PLAN_THRU_DATE)
   ORDER BY i.IDEM_TYPE,i.IDEM_REF,i.IDEM_DUE_DATE ;

BEGIN
BEGIN
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'IDO' ;-- 'IDM' ; Changed 03/07
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END;
FOR I IN I_DEMAND_CUR(v_date_set)
LOOP
  MY_ORD_QTY   := ROUND((I.IDEM_QTY - I.IDEM_ISS_QTY) * I.IDEM_UM_SCALAR,4);
  MY_DOCK_DEL_DATE  := NULL;
  MY_DUE_DATE       := Cal_Date(MY_CCN,I.IDEM_DUE_DATE,0,MY_WRKD_TYPE);
  my_due_time       := i.idem_due_time; -- PRD 1026
 IF I.IDEM_TYPE    = 'I' THEN
    MY_SOURCE       := 'IND';
 ELSIF i.idem_type   = 'D' THEN
    MY_SOURCE  := 'DEP' ;
 ELSE
  BEGIN -- MRD 835-122
    INSERT INTO PSMRPNET(CCN,mps_type,mrp_cycle_id,PSI_REQ)
    VALUES(my_ccn, my_mps_type,my_cycle,i.PSI_REQ);
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      NULL;
  END;
    MY_SOURCE  := 'PRD' ;
 END IF;
 MY_REFERENCE      := I.IDEM_REF;
 MY_REF_LINE       := ' ';
 MY_MOVE_FLAG      := ' ';
 g_net_det_allow_substitute := i.allow_substitute; -- PRD 1026
 g_sub_priority_asc := i.subpr_asc;                -- PRD 1026
 g_sub_excl_grp     := i.sub_excl_grp ; -- PRD 1026
 MRGENU_MRGENREQ;
 MRGENU_ADD_NET_DET;
END LOOP;
g_net_det_allow_substitute := ' '; -- PRD 1026
g_sub_priority_asc := ' ';
END MRGENU_I_DEMAND;

/*******************************************
      PROCESS SALES ORDERS RECORDS
*******************************************/

PROCEDURE MRGENU_SO IS
v_date_set VARCHAR2(1);
m_d_time varchar2(6);
CURSOR SO_CUR(p_date_set VARCHAR2) IS
    SELECT P_SOMRP.SO,P_SOMRP.SO_LINE,P_SOMRP.SO_LINE_UM_SCALAR,SO_DEL.SO_DELIVERY,
        SO_DEL.ORDERED_QTY,SO_DEL.CANC_QTY,SO_DEL.TOT_SHIP_QTY,
      NVL(DECODE(p_date_set,'1',so_del.sched_date, '2',a.plan_sched_date,'3',a.firm_sched_date,
          '4',a.prom_sched_date, so_del.sched_date),so_del.sched_date) sched_date,
      NVL(DECODE(p_date_set,'1',so_del.sched_time, '2',a.plan_sched_time,'3',a.firm_sched_time,
          '4',a.prom_sched_time, so_del.sched_time),so_del.sched_time) sched_time,
        SO_DEL.TOT_COM_QTY,P_SOMRP.SALES_CCN
        ,DECODE(g_cyc_substitute,'Y',DECODE(NVL(so.sub_method,' '),' ',' ','Y'),' ') allow_substitute -- PRD 1026
        ,hdr.customer,hdr.cus_buy_loc, hdr.subpr_asc,NVL(a.movable,' ') movable, hdr.sub_excl_grp -- PRD 1026
    FROM P_SOMRP,SO_DEL,SO, sodeladd a, so_hdr hdr
    WHERE
   (P_SOMRP.CCN    = MY_CCN)                   AND
   (P_SOMRP.MAS_LOC  = MY_MAS_LOC)             AND
   (P_SOMRP.ITEM   = MY_ITEM)                  AND
   (P_SOMRP.REVISION = MY_REVISION)            AND
   (SO_DEL.SALES_CCN = P_SOMRP.SALES_CCN)      AND
    (SO_DEL.SO = P_SOMRP.SO)                   AND
    (SO_DEL.SO_LINE = P_SOMRP.SO_LINE)         AND
    (SO_DEL.SO_DELIVERY = P_SOMRP.SO_DELIVERY) AND
    (SO.SALES_CCN = P_SOMRP.SALES_CCN)         AND
    (SO.SO = P_SOMRP.SO)                       AND
    (SO.SO_LINE = P_SOMRP.SO_LINE)             AND
    (NVL(SO.PRP,'N') != 'Y')                   AND
    -- PRD 1026
    a.sales_ccn = so_del.sales_ccn             AND
    a.so = so_del.so                           AND
    a.so_line = so_del.so_line                 AND
    a.so_delivery = so_del.so_delivery         AND
    ((a.movable = 'Y' AND so.item = p_somrp.item AND so.revision = p_somrp.revision) OR
    (a.movable = ' ' AND  (NVL(so_del.sub_item,' ') =  ' ' AND so.item = p_somrp.item AND
    so.revision = p_somrp.revision)OR
    (NVL(so_del.sub_item,' ') <>  ' ' AND so_del.sub_item = p_somrp.item AND
    so_del.sub_rev = p_somrp.revision)))       AND
    (hdr.sales_ccn = so.sales_ccn)             AND  (hdr.so = so.so)     AND
    -- end PRD 1026
   ((SO_DEL.ORDERED_QTY - SO_DEL.CANC_QTY - SO_DEL.TOT_SHIP_QTY - SO_DEL.TOT_COM_QTY) > 0)     AND
   (NVL(DECODE(p_date_set,'1',so_del.sched_date, '2',a.plan_sched_date,'3',a.firm_sched_date,
   '4',a.prom_sched_date, so_del.sched_date),so_del.sched_date) <= MY_PLAN_THRU_DATE)
   ORDER BY SO_DEL.SALES_CCN,SO_DEL.SO,SO_DEL.SO_LINE,SO_DEL.SO_DELIVERY;

BEGIN
BEGIN
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'SO' ;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END;
FOR I IN SO_CUR(v_date_set)
LOOP
  MY_ORD_QTY        := ROUND((I.ORDERED_QTY - I.CANC_QTY - I.TOT_SHIP_QTY - I.TOT_COM_QTY)
                                                   * I.SO_LINE_UM_SCALAR,4);
  U_Rescom('SO',MY_CCN,MY_MAS_LOC,I.SO,I.SO_LINE,I.SO_DELIVERY,GV_RESV_FLAG,GV_RESV_QTY);
  MY_ORD_QTY        := MY_ORD_QTY - GV_RESV_QTY;
  MY_DOCK_DEL_DATE  := NULL;
  my_due_time       := i.sched_time;    -- PRD 1026
  my_lt_in_hrs      := ' '         ;    -- PRD 1026
  g_sub_excl_grp    := i.sub_excl_grp ; -- PRD 1026
   msg('B:Date Set:'||v_date_set||':Sched date:'||I.SCHED_DATE||':sched time:'||I.SCHED_time||':my due date:'||my_due_date||':due time:'||my_due_time, 1001);
  MY_DUE_DATE       := Cal_Date(MY_CCN,I.SCHED_DATE,0,MY_WRKD_TYPE);
  MY_SOURCE         := 'SO';
  msg('A:Date Set:'||v_date_set||':Sched date:'||I.SCHED_DATE||':sched time:'||I.SCHED_time||':my due date:'||my_due_date||':due time:'||my_due_time, 1002);
  --- PRD 1026
  IF i.movable = 'Y' THEN
    g_net_det_allow_substitute := i.allow_substitute;
    g_sub_priority_asc:= i.subpr_asc ;
    g_demand_customer := i.customer;
    g_cus_buy_loc     := i.cus_buy_loc;
  ELSE
    g_net_det_allow_substitute := ' ';
    g_sub_priority_asc:= ' ' ;
    g_demand_customer := ' ';
    g_cus_buy_loc     := ' ';
 END IF; -- end PRD 1026
  MY_REFERENCE      := I.SO;
  MY_REF_LINE       := I.SO_LINE;
  MY_MOVE_FLAG      := ' ';
  g_extra_pegged_demand_qty := 0;
  Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'SO',MY_CCN,MY_MPS_TYPE,MY_CYCLE,I.SALES_CCN,MY_MAS_LOC,
                        I.SO,I.SO_LINE,I.SO_DELIVERY,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                        MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,
                        MY_PROC_SEQ,g_cpo_for_incr,g_extra_pegged_demand_qty);

  IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0)  > 0 THEN
     MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
  END IF;
   MRGENU_MRGENREQ;
   MRGENU_ADD_NET_DET;
  IF NVL(g_extra_pegged_demand_qty,0) > 0  AND  NVL(g_cpo_for_incr,' ') = 'Y' THEN
    MY_ORD_QTY := g_extra_pegged_demand_qty;
    MRGENU_MRGENREQ;
    MRGENU_ADD_NET_DET;
  END IF;
END LOOP;
  g_net_det_allow_substitute := ' '; --PRD 1026
  g_demand_customer := ' ';
  g_cus_buy_loc     := ' ';
  g_sub_priority_asc:= ' ' ;

END MRGENU_SO;

/*
******************************************
      PROCESS CONTRACT MATERIAL LINES
******************************************
*/
PROCEDURE MRGENU_CM IS
CURSOR CM_CUR IS SELECT P_CMMRP.CM_NUM,P_CMMRP.CMMT_LINE,CMMT.UM_SCALAR,
                       ORD_QTY,CANC_QTY,SHIP_QTY,SCHED_DATE,COM_QTY,ACCEPTED_QTY
    FROM P_CMMRP,CMMT
   WHERE
   (P_CMMRP.CCN    = MY_CCN)                   AND
   (CMMT_MAS_LOC  = MY_MAS_LOC)        AND
   (CMMT_ITEM   = MY_ITEM)             AND
   (CMMT_REVISION = MY_REVISION)       AND
   (CMMT.CCN = P_CMMRP.CCN)                AND
    (CMMT.CM_NUM = P_CMMRP.CM_NUM)     AND
    (NVL(CMMT.AVAILABLE_PRP,'N') != 'Y') AND
  (CMMT.NETTABLE = 'Y') AND
    (CMMT.CMMT_LINE = P_CMMRP.CMMT_LINE) AND
   ((ORD_QTY - CANC_QTY - SHIP_QTY - COM_QTY) > 0)     AND
   (SCHED_DATE <= MY_PLAN_THRU_DATE)
   ORDER BY CMMT.CCN,CMMT.CM_NUM,CMMT.CMMT_LINE
   ;
BEGIN

FOR I IN CM_CUR LOOP
  MY_ORD_QTY        := ROUND((I.ORD_QTY - I.CANC_QTY - I.SHIP_QTY - I.COM_QTY )
                                                   * I.UM_SCALAR,4);
  U_Rescom('CM',MY_CCN,MY_MAS_LOC,I.CM_NUM,I.CMMT_LINE,I.CMMT_LINE,GV_RESV_FLAG,GV_RESV_QTY);
  MY_ORD_QTY        := MY_ORD_QTY - GV_RESV_QTY;
  MY_DOCK_DEL_DATE  := NULL;
  MY_DUE_DATE       := Cal_Date(MY_CCN,I.SCHED_DATE,0,MY_WRKD_TYPE);
  MY_SOURCE         := 'CM';
  MY_REFERENCE      := I.CM_NUM;
  MY_REF_LINE       := I.CMMT_LINE;
  MY_MOVE_FLAG      := ' ';
  g_extra_pegged_demand_qty := 0;
  Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'CM',MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_CCN,MY_MAS_LOC,
                        I.CM_NUM,I.CMMT_LINE,I.CMMT_LINE,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                        MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,
                             MY_PROC_SEQ,g_cpo_for_incr,g_extra_pegged_demand_qty) ;
   IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN
     MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
   END IF;
   MRGENU_MRGENREQ;
   MRGENU_ADD_NET_DET;
  IF NVL(g_extra_pegged_demand_qty,0)  > 0 AND  NVL(g_cpo_for_incr,' ') = 'Y' THEN
     MY_ORD_QTY := g_extra_pegged_demand_qty;
    MRGENU_MRGENREQ;
    MRGENU_ADD_NET_DET;
  END IF;
END LOOP;
END MRGENU_CM;

/*
******************************************
      PROCESS CR Demands
******************************************
*/
PROCEDURE MRGENU_CR(P_FIRM CHAR,P_FCST CHAR) IS

CURSOR CR_ITEM_CUR(P_FIRM CHAR,P_FCST CHAR) IS SELECT
ROUND(
        (
        (NVL(B.DIS_ORDER_QTY,0) - NVL(B.SHIP_QTY,0) - NVL(B.COMMIT_QTY,0) - NVL(B.CANC_QTY,0))
                * DECODE(NVL(A.UM_SCALAR,0),0,1,NVL(A.UM_SCALAR,0))
        ),4) CR_ORDER_QTY,
B.REQD_DATE,DECODE(B.QTY_QUAL,'F','CRR','C','CRR','CRP') CR_SOURCE,
B.CNT_NUM,B.CR_CNTDT_SEQ
FROM CR_CNTHD A,CR_CNTDT B
WHERE
A.CCN = MY_CCN AND
A.MAS_LOC = MY_MAS_LOC AND
A.ITEM = MY_ITEM AND
A.REVISION = MY_REVISION AND
B.SALES_CCN = A.SALES_CCN AND
B.CNT_NUM = A.CNT_NUM AND
A.CNT_ACTIVE = 'A' AND
A.NETTABLE = 'Y' AND
(NVL(B.DIS_ORDER_QTY,0) - NVL(B.SHIP_QTY,0) - NVL(B.COMMIT_QTY,0) - NVL(B.CANC_QTY,0)) > 0 AND
(B.REQD_DATE IS NULL OR B.REQD_DATE <= MY_PLAN_THRU_DATE) AND
(
        (DECODE(P_FIRM,'Y',QTY_QUAL,' ') IN ('F','C'))
        OR
        (DECODE(P_FCST,'Y',QTY_QUAL,' ') = 'P')
)
ORDER BY B.SALES_CCN,B.CNT_NUM,B.CR_CNTDT_SEQ;

CURSOR CR_CNT_FIRM_CUR IS
SELECT TRADING_PARTNER,DESTINATION,CR_CFMRP_REQD_DATE,CR_CPFRP_QTY
FROM CR_CFMRP
WHERE
CCN = MY_CCN AND
MAS_LOC = MY_MAS_LOC AND
ITEM = MY_ITEM AND
REVISION = MY_REVISION AND
CR_CFMRP_REQD_DATE <= MY_PLAN_THRU_DATE AND
CR_CPFRP_QTY > 0;

CURSOR CR_CNT_FCST_CUR IS
SELECT TRADING_PARTNER,DESTINATION,CR_CPMRP_REQD_DATE,QTY
FROM CR_CPMRP
WHERE
CCN = MY_CCN AND
MAS_LOC = MY_MAS_LOC AND
ITEM = MY_ITEM AND
REVISION = MY_REVISION AND
CR_CPMRP_REQD_DATE <= MY_PLAN_THRU_DATE AND
QTY > 0;

BEGIN
FOR I IN CR_ITEM_CUR(P_FIRM,P_FCST) LOOP
  MY_ORD_QTY        := I.CR_ORDER_QTY;
  MY_DOCK_DEL_DATE  := NULL;
  MY_DUE_DATE       := Cal_Date(MY_CCN,I.REQD_DATE,0,MY_WRKD_TYPE);
  MY_SOURCE         := I.CR_SOURCE;
  MY_REFERENCE      := I.CNT_NUM;
  MY_REF_LINE       := I.CR_CNTDT_SEQ;
  MY_MOVE_FLAG      := ' ';
  GV_PEGGED_FLAG    := ' ';
  MRGENU_MRGENREQ;
  MRGENU_ADD_NET_DET;
END LOOP;

IF P_FIRM = 'Y' THEN
        FOR I IN CR_CNT_FIRM_CUR LOOP
          MY_ORD_QTY        := I.CR_CPFRP_QTY;
          MY_DOCK_DEL_DATE  := NULL;
          MY_DUE_DATE       := Cal_Date(MY_CCN,I.CR_CFMRP_REQD_DATE,0,MY_WRKD_TYPE);
          MY_SOURCE         := 'CNR';
          MY_REFERENCE      := I.TRADING_PARTNER;
          MY_REF_LINE       := I.DESTINATION;
          MY_MOVE_FLAG      := ' ';
          GV_PEGGED_FLAG    := ' ';
          MRGENU_MRGENREQ;
          MRGENU_ADD_NET_DET;
        END LOOP;
END IF;

IF P_FCST = 'Y' THEN
        FOR I IN CR_CNT_FCST_CUR LOOP
          MY_ORD_QTY        := I.QTY;
          MY_DOCK_DEL_DATE  := NULL;
          MY_DUE_DATE       := Cal_Date(MY_CCN,I.CR_CPMRP_REQD_DATE,0,MY_WRKD_TYPE);
          MY_SOURCE         := 'CNP';
          MY_REFERENCE      := I.TRADING_PARTNER;
          MY_REF_LINE       := I.DESTINATION;
          MY_MOVE_FLAG      := ' ';
          GV_PEGGED_FLAG    := ' ';
          MRGENU_MRGENREQ;
          MRGENU_ADD_NET_DET;
        END LOOP;
END IF;

END MRGENU_CR;

/*
************************************************
    PROCESS FORECAST RECORDS
************************************************
*/
--MRD 772
PROCEDURE MRGENU_FORECAST IS
CURSOR FORECAST_CUR IS
   SELECT  FORECAST_QTY,ADJUSTMENT_QTY,FC_QTY,PLAN_BOM_QTY,
      CONSUMED_QTY,FORECAST_DATE,DEMAND_STREAM
   FROM S_FCOND
   WHERE(PROCESS_ID = MY_PROCESS_ID)AND MAS_LOC = my_mas_loc AND (ITEM   = MY_ITEM) AND  (REVISION = MY_REVISION)
      AND((FORECAST_QTY + ADJUSTMENT_QTY + PLAN_BOM_QTY + FC_QTY - CONSUMED_QTY) > 0)
      AND(FORECAST_DATE BETWEEN MY_DEM_FENCE AND MY_PLAN_THRU_DATE)
    ORDER BY DEMAND_STREAM,FORECAST_DATE  ;
BEGIN
FOR I IN FORECAST_CUR LOOP
  MY_ORD_QTY        :=  I.FORECAST_QTY + I.ADJUSTMENT_QTY +
                        I.PLAN_BOM_QTY + I.FC_QTY - I.CONSUMED_QTY;
  MY_DOCK_DEL_DATE  := NULL;
  MY_DUE_DATE       := Cal_Date(MY_CCN,I.FORECAST_DATE,0,MY_WRKD_TYPE);
 MY_SOURCE         := 'FOR';
 MY_REFERENCE      := I.DEMAND_STREAM;
 MY_REF_LINE       := ' ';
 MY_MOVE_FLAG      := ' ';
 MRGENU_MRGENREQ;
 MRGENU_ADD_NET_DET;
END LOOP;
END MRGENU_FORECAST;

/*
************************************************
    PROCESS FORECAST RECORDS
  (FOR FORECAST GR THAN DEMAND)
************************************************
*/
PROCEDURE MRGENU_FORDEM IS
CURSOR FORDEM_CUR IS SELECT DEMAND_STREAM,FORECAST_DATE,(QTY + ADJUSTMENT_QTY + PLAN_BOM_QTY + FC_QTY)
                        FINAL_QTY
                        FROM FORECAST
                         WHERE
                       (CCN = MY_CCN)           AND
                        (MAS_LOC = MY_MAS_LOC)   AND
                        (MPS_TYPE = MY_MPS_TYPE) AND
                       (ITEM = MY_ITEM)         AND
                       (REVISION = MY_REVISION) AND
                        ((QTY + ADJUSTMENT_QTY + PLAN_BOM_QTY + FC_QTY) > 0) AND
                        (FORECAST_DATE >= MY_DEM_FENCE) AND
                        (FORECAST_DATE <= MY_PLAN_THRU_DATE)
                        ORDER BY DEMAND_STREAM,FORECAST_DATE ;
BEGIN
FOR I IN FORDEM_CUR LOOP
    MY_ORD_QTY        := I.FINAL_QTY ;
    MY_DOCK_DEL_DATE  := NULL;
    MY_DUE_DATE       := Cal_Date(MY_CCN,I.FORECAST_DATE,0,MY_WRKD_TYPE);
    MY_SOURCE         := 'FOR';
    MY_REFERENCE      := I.DEMAND_STREAM;
    MY_REF_LINE       := NULL;
    MY_MOVE_FLAG      := ' ';
    MRGENU_MRGENREQ;
    MRGENU_ADD_NET_DET;
END LOOP;
END MRGENU_FORDEM;

/*
*******************************************
        PROCESS PURCHASE ORDERS
*******************************************
*/

PROCEDURE MRGENU_PO
IS
  CURSOR PO_CUR(p_date_set VARCHAR2 ) IS
    SELECT POM.PUR_CCN
          ,POM.PO_NUM
          ,POM.PO_LINE
          ,--- sched/ reqd date/time cjanged in PRD 1026
           NVL(DECODE(P_DATE_SET, '1', PD.SCHED_DATE, '2', A.PLAN_SCHED_DATE, '3', A.FIRM_SCHED_DATE, '4', A.PROM_SCHED_DATE, PD.SCHED_DATE)
          ,PD.SCHED_DATE) SCHED_DATE
          ,NVL(DECODE(P_DATE_SET, '1', PD.SCHED_TIME, '2', A.PLAN_SCHED_TIME, '3', A.FIRM_SCHED_TIME, '4', A.PROM_SCHED_TIME, PD.SCHED_TIME)
          ,PD.SCHED_TIME) SCHED_TIME
          ,ROUND((PD.QTY - PD.REC_QTY - PD.CONSIGN_QTY) * POM.PO_UM_SCALAR
          ,4) PO_FINAL_QTY
          ,-- added consign_qty for prd1106
           PD.MRP_MOVABLE
          ,PO.DEMAND_SOURCE
          ,NVL(DECODE(P_DATE_SET, '1', PO.REQD_DATE, '2', B.PLAN_REQD_DATE, '3', B.FIRM_REQD_DATE, '4', B.PROM_REQD_DATE, PO.REQD_DATE)
          ,PO.REQD_DATE) LINE_REQD_DATE
          ,NVL(DECODE(P_DATE_SET, '1', PO.REQD_TIME, '2', B.PLAN_REQD_TIME, '3', B.FIRM_REQD_TIME, '4', B.PROM_REQD_TIME, PO.REQD_TIME)
          ,PO.REQD_TIME) LINE_REQD_TIME
          ,ROUND(PO.QTY_ORD * POM.PO_UM_SCALAR, 4) LINE_QTY
          ,WC
          ,NVL(MAT_SUPPLY, G_4_NULL) MAT_SUPPLY
          ,PD.PO_DEL_NUM -- MRD 772 new
          ,DECODE(NVL(PO.COMP_SUB_METHOD, ' ')
          ,' '
          ,' '
          ,'Y') ALLOW_SUBSTITUTE --PRD 1026
      FROM PO_MRP POM
          ,PO_DEL PD
          ,PO
          ,PODELADD A
          ,POADD B
          -- 2010/04/16 CR)TAKEUCHI ADD - SATRT V01.001
          ,po_hdr poh
          -- 2010/04/16 CR)TAKEUCHI ADD - END   V01.001
      WHERE
        (POM.CCN = MY_CCN)                           AND
        (POM.MAS_LOC = MY_MAS_LOC)                   AND
        (POM.ITEM = MY_ITEM)                         AND
        (POM.REVISION = MY_REVISION)                 AND
        -- 2010/04/16 CR)TAKEUCHI ADD - SATRT V01.002
        (poh.pur_ccn = po.pur_ccn)                   AND
        (poh.po_num = po.po_num)                     AND
        (poh.po_type != c_po_type_mat_supply)        AND
        -- 2010/04/16 CR)TAKEUCHI ADD - END   V01.002
        (POM.PUR_CCN = PD.PUR_CCN)                   AND
        (POM.PO_NUM = PD.PO_NUM)                     AND
        (POM.PO_LINE = PD.PO_LINE)                   AND
        (NVL(DECODE(p_date_set,'1',pd.sched_date,'2',a.plan_sched_date,'3',a.firm_sched_date,'4', a.prom_sched_date,pd.sched_date),pd.sched_date) <= MY_PLAN_THRU_DATE) AND
--      ((PD.QTY - PD.REC_QTY) > 0)                  AND
        ((PD.QTY - PD.REC_QTY - PD.CONSIGN_QTY) > 0) AND  -- added consign_qty for prd1106
        (PO.PUR_CCN = PD.PUR_CCN)                    AND
        (PO.PO_NUM = PD.PO_NUM)                      AND
        (PO.PO_LINE = PD.PO_LINE)                    AND
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
        ((my_module = 'MRP' AND po.user_alpha1 = g_budget_group ) OR my_module != 'MRP' ) AND
        -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
        (NVL(PO.PRP,'N') != 'Y')                     AND
        (a.pur_ccn = pd.pur_ccn )                    AND
        (a.po_num  = pd.po_num)                      AND
        (a.po_line = pd.po_line)                     AND
        (a.po_del_num = pd.po_del_num)               AND
        (b.pur_ccn    = po.pur_ccn)                  AND
        (b.po_num     = po.po_num)                   AND
        (b.po_line    = po.po_line)
    ORDER BY
       PD.PUR_CCN,PD.PO_NUM,PD.PO_LINE,PD.SCHED_DATE,PD.PO_DEL_NUM;

CURSOR POBOM_CUR(PBPUR_CCN VARCHAR2,PBPO_NUM VARCHAR2,PBPO_LINE VARCHAR2) IS
       SELECT  POB.COMP_ITEM,POB.COMP_REV,(POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) POB_FINAL_QTY,
               ITM.MASTSCHED,ITM.LLC,ITM.PLANNED,POB.MS_POBOM_USEQ,ITM.STOCK_UM,pob.pick_date,
               pob.pick_time
       FROM MS_POBOM POB,ITEM_CCN ITM
       WHERE
        (POB.PUR_CCN = PBPUR_CCN)        AND
       (POB.PO_NUM = PBPO_NUM)           AND
       (POB.PO_LINE = PBPO_LINE)         AND
       (NVL(POB.PRP,'N') != 'Y')         AND
       (POB.REQD_QTY <> 0)               AND
       ((POB.REQD_QTY > 0 AND ((POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) > 0)) OR
       (POB.REQD_QTY < 0 AND ((POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) < 0)) )     AND
         (NVL(POB.DEL_,'N') != 'Y')      AND
       (ITM.CCN = MY_CCN)                AND
       (ITM.ITEM = POB.COMP_ITEM)        AND
       (ITM.REVISION = POB.COMP_REV)     AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY POB.COMP_ITEM,POB.COMP_REV,POB.MS_POBOM_USEQ ;

CURSOR POORGBOM_CUR(PBPUR_CCN VARCHAR2,PBPO_NUM VARCHAR2,PBPO_LINE VARCHAR2) IS
       SELECT  POB.COMP_ITEM,POB.COMP_REV,(POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) POB_FINAL_QTY,
               ITM.MASTSCHED,ITM.LLC,ITM.PLANNED,POB.MSORGBOM_USEQ,ITM.STOCK_UM
       FROM MSORGBOM POB,ITEM_CCN ITM
       WHERE
        (POB.PUR_CCN = PBPUR_CCN)        AND
       (POB.PO_NUM = PBPO_NUM)           AND
       (POB.PO_LINE = PBPO_LINE)         AND
       (NVL(POB.PRP,'N') != 'Y')         AND
       (POB.REQD_QTY <> 0)               AND
       ((POB.REQD_QTY > 0 AND ((POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) > 0)) OR
       (POB.REQD_QTY < 0 AND ((POB.REQD_QTY - POB.ISSUE_QTY - POB.COMMIT_QTY) < 0)) )     AND
       (NVL(POB.DEL_,'N') != 'Y')      AND
       (ITM.CCN = MY_CCN)                AND
       (ITM.ITEM = POB.COMP_ITEM)        AND
       (ITM.REVISION = POB.COMP_REV)     AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
        ORDER BY POB.COMP_ITEM,POB.COMP_REV,POB.MSORGBOM_USEQ ;



LV_NEW_PO_LINE  CHAR;
LV_OLD_PUR_CCN  PO.PUR_CCN%TYPE;
LV_OLD_PO_NUM   PO.PO_NUM%TYPE;
LV_OLD_PO_LINE  PO.PO_LINE%TYPE;

ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
ASSEM_REV       ITEM_CCN.REVISION%TYPE;
ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
ASSEM_PQX       NET_DET.PQX%TYPE;
ASSEM_TYPE     NET_DET.MPS_TYPE%TYPE;

LV_START_DATE   DATE;
LV_LT                   NUMBER;
--MRD 772
v_found    BOOLEAN := FALSE;
v_row      MRENTALC%ROWTYPE;
 -- PRD 1026
v_date_set    VARCHAR2(1);
lv_start_time    VARCHAR2(6);
BEGIN
/* ********** SAVE PARENT INFORMATION ********* */
ASSEM_ITEM := MY_ITEM;
ASSEM_REV  := MY_REVISION;
ASSEM_LLC  := MY_LLC;
ASSEM_NET_SEQ := MY_NET_SEQ;
ASSEM_PQX     := MY_PQX;
ASSEM_TYPE    := MY_MPS_TYPE;
LV_NEW_PO_LINE := ' ';
LV_OLD_PUR_CCN := ' ';
LV_OLD_PO_NUM := ' ';
LV_OLD_PO_LINE := ' ';
-- PRD 1026
BEGIN
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'PO' ;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END; -- end PRD 1026
   FOR I IN PO_CUR(v_date_set)
   LOOP
      MY_ITEM            := ASSEM_ITEM;
      MY_REVISION        := ASSEM_REV;
      MY_LLC             := ASSEM_LLC;
      MY_NET_SEQ         := ASSEM_NET_SEQ;
      MY_PQX             := ASSEM_PQX;
      MY_MPS_TYPE        := ASSEM_TYPE;
      MY_ORD_QTY         := I.PO_FINAL_QTY;
      MY_DOCK_DEL_DATE   := I.SCHED_DATE;
      MY_DUE_DATE        := MRGENU_DUE_DATE;
      MY_SOURCE          := 'PO';
      MY_REFERENCE       := I.PO_NUM;
      MY_REF_LINE        := I.PO_LINE;
      MY_MOVE_FLAG       := I.MRP_MOVABLE;
      MY_DATA_FOR_PO     := 'Y';
      MY_ORDER_DEL_NUM   := I.PO_DEL_NUM;     --prd1113

      IF NVL(I.DEMAND_SOURCE,' ') != ' ' THEN
         GV_PEGGED_FLAG := 'Y';
      ELSE
         GV_PEGGED_FLAG := 'N';
      END IF;
      g_wc := g_4_null;
      g_location := g_4_null;
      MRGENU_MRGENREP;
      MRGENU_ADD_NET_DET;
      g_wc := i.WC;

      -- jni 03/12/2001 - mrd 257

      IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
         mrgenu_past_exc;
      END IF;

      /* IF A NEW PO LINE THEN EXPLODE PO BOM FOR MAT SUPPLY ITEMS*/
      IF (LV_OLD_PUR_CCN = I.PUR_CCN) AND
         (LV_OLD_PO_NUM  = I.PO_NUM)  AND
         (LV_OLD_PO_LINE = I.PO_LINE) THEN
            LV_NEW_PO_LINE := 'N';
      ELSE
         LV_NEW_PO_LINE := 'Y';
         LV_OLD_PUR_CCN := I.PUR_CCN;
         LV_OLD_PO_NUM  := I.PO_NUM;
         LV_OLD_PO_LINE := I.PO_LINE;
         IF I.LINE_REQD_DATE = TO_DATE('10142073','MMDDYYYY') OR
            I.LINE_REQD_DATE = TO_DATE('01011800','MMDDYYYY') THEN
               LV_START_DATE := I.LINE_REQD_DATE;
               lv_start_time := i.line_reqd_time; -- PRD 1026
         END IF;
         -- PRD 1026-2
         IF g_cyc_substitute = 'Y' AND i.allow_substitute = 'Y' AND my_move_flag = 'Y' THEN
            BEGIN
              SELECT NVL(subpr_asc,' '), sub_exc_grp INTO g_sub_priority_asc, g_sub_exc_grp
              FROM ms_pobhd hdr
              WHERE (i.pur_ccn = hdr.pur_ccn) AND
                    (i.po_num = hdr.po_num) AND (i.po_line = hdr.po_line);
              g_net_det_allow_substitute := i.allow_substitute ;
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                g_sub_priority_asc         := ' ';
                g_sub_exc_grp              := ' ';
            END;
         ELSE
            g_net_det_allow_substitute := ' ';
            g_sub_bom_useq             := ' ';
            g_sub_priority_asc         := ' ';
            g_sub_exc_grp              := ' ';
         END IF;
      END IF;
      IF i.MAT_SUPPLY = 'Y' AND LV_NEW_PO_LINE = 'Y' THEN -- MRD 772 New
            BEGIN
             SELECT location  INTO g_location FROM MRENTITY
             WHERE CCN = my_ccn AND
                   WC = i.WC;
            EXCEPTION WHEN NO_DATA_FOUND THEN
             g_location := ' ';
            END ;

            v_found := FALSE;
            IF g_wc != g_4_null THEN
               v_found := get_mrentalc_row(my_ccn,my_mas_loc,my_item,my_revision,i.line_reqd_date,g_wc,v_row);
            END IF;
            IF v_found THEN
               lv_lt := v_row.lead_time;
            ELSE
               LV_LT := GV_FIX_LT + (GV_VAR_LT * I.LINE_QTY);
            END IF;
            LV_LT := CEIL(LV_LT);
            IF LV_LT > 0 THEN
               LV_LT := LV_LT - 1;
            END IF;
            LV_LT := LV_LT + 1;
--            LV_START_DATE := Cal_Date(MY_CCN,I.LINE_REQD_DATE, - LV_LT,MY_WRKD_TYPE);    23448soln
            U_Cal_Lt(my_ccn, ' ',my_wrkd_type,i.line_reqd_date,my_due_time,lv_start_date,my_due_time,lv_lt,my_lt_in_hrs,
              0,' ',0,' ',0, ' ', ' ','Y')  ;


            LV_START_DATE := NVL(LV_START_DATE,TO_DATE('01011800','MMDDYYYY'));
            LV_START_DATE := GREATEST(LV_START_DATE,TO_DATE('01011800','MMDDYYYY'));
            lv_start_time := my_due_time; -- PRD 1026
            IF my_move_flag = ' ' OR g_mfg_iom_flag = ' ' THEN -- PRD 1026
                FOR PB IN POBOM_CUR(I.PUR_CCN,I.PO_NUM,I.PO_LINE)
                LOOP
                  IF PB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                    MRGENU_MRPEXC(I.PO_NUM) ;
                  END IF;
                  MY_ITEM := PB.COMP_ITEM;
                  MY_REVISION := PB.COMP_REV;
                  U_Rescom('POB',I.PUR_CCN,MY_MAS_LOC,I.PO_NUM,I.PO_LINE,PB.MS_POBOM_USEQ,GV_RESV_FLAG,GV_RESV_QTY);
                    PB.POB_FINAL_QTY := PB.POB_FINAL_QTY - GV_RESV_QTY;
                  MY_ORD_QTY := PB.POB_FINAL_QTY;
                  MY_DOCK_DEL_DATE := NULL;
                  my_dock_del_time := NULL; -- PRD 1026
                  g_sub_bom_useq   := pb.ms_pobom_useq ;
                  MY_DUE_DATE      := NVL(pb.pick_date, lv_start_date);
                  MY_DUE_TIME      := NVL(pb.pick_time,lv_start_time);  -- end PRD 1026
                  MY_SOURCE := 'POB';
                  IF MY_MODULE != 'MRP' OR PB.MASTSCHED != 'Y' THEN
                      MY_REFERENCE := I.PO_NUM;
                      MY_REF_LINE := I.PO_LINE;
                      MY_MOVE_FLAG := ' ';
                      MY_ASSEM := ASSEM_ITEM;
                      MY_ASSEM_REVISION := ASSEM_REV;
                      MY_LLC := LPAD(TO_CHAR(PB.LLC),3,'0');
                      IF MY_ORD_QTY > 0 THEN
                        MY_PQX := 'Q' ;
                      ELSE
                        MY_PQX := 'N';
                      END IF;
                      NEXT_DET_SEQ ;
                      MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                      IF MY_MODULE = 'MPS' AND PB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                        MY_MPS_TYPE := 'CPO';
                      END IF;
                      MY_SCHED_CODE := ' ';
                      MY_RTNG_USED  := ' ';
                      MY_START_DATE := NULL;
                      MY_WO_ORD_QTY := 0;
                      g_extra_pegged_demand_qty := 0;
                      Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'POB',MY_CCN,MY_MPS_TYPE,MY_CYCLE,I.PUR_CCN,MY_MAS_LOC,
                        I.PO_NUM,I.PO_LINE,PB.MS_POBOM_USEQ,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                        MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,MY_PROC_SEQ,g_cpo_for_incr,
                        g_extra_pegged_demand_qty ) ;
                      IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN
                        MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
                      END IF;
                      IF MY_MPS_TYPE != 'CPO' THEN
                          MRGENU_ADD_HDR_COMP(MY_LLC,PB.COMP_ITEM,PB.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                      END IF;
                      MRGENU_ADD_NET_DET;
                      IF NVL(g_extra_pegged_demand_qty,0)  > 0  AND NVL(g_cpo_for_incr,' ') = 'Y' THEN
                        MY_PQX := 'Q' ;
                        NEXT_DET_SEQ ;
                        MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                        MY_ORD_QTY := g_extra_pegged_demand_qty;
                        IF MY_MPS_TYPE != 'CPO' THEN
                          MRGENU_ADD_HDR_COMP(MY_LLC,PB.COMP_ITEM,PB.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                        END IF;
                        MRGENU_ADD_NET_DET;
                      END IF;

                      /* ********* RESTORE PARENT INFORMATION ********* */
                      MY_ITEM            := ASSEM_ITEM;
                      MY_REVISION        := ASSEM_REV;
                      MY_LLC             := ASSEM_LLC;
                      MY_NET_SEQ         := ASSEM_NET_SEQ;
                      MY_PQX             := ASSEM_PQX;
                      MY_MPS_TYPE        := ASSEM_TYPE;
                    end if;
                  END LOOP; -- POBOM_CUR cursosr
            ------------ New insertion
              ELSE  -- Move Flag
                FOR PB IN PoorgBOM_CUR(I.PUR_CCN,I.PO_NUM,I.PO_LINE)
                LOOP
                  IF PB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                    MRGENU_MRPEXC(i.PO_NUM) ;
                  END IF;
                  MY_ITEM := PB.COMP_ITEM;
                  MY_REVISION := PB.COMP_REV;
                  U_Rescom('POB',i.PUR_CCN,MY_MAS_LOC,i.PO_NUM,i.PO_LINE,PB.MSORGBOM_USEQ,GV_RESV_FLAG,GV_RESV_QTY);
                      PB.POB_FINAL_QTY := PB.POB_FINAL_QTY - GV_RESV_QTY;
                  MY_ORD_QTY := PB.POB_FINAL_QTY;
                  -- changed by ms
                  MY_DOCK_DEL_DATE := NULL;
                  my_dock_del_time := NULL;
                  g_sub_bom_useq   := pb.msorgbom_useq ; -- PRD 1026
                  MY_DUE_DATE := LV_START_DATE;
                  my_due_time := lv_start_time;
                  MY_SOURCE := 'POB';
                  IF MY_MODULE != 'MRP' OR PB.MASTSCHED != 'Y' THEN
                    MY_REFERENCE := i.PO_NUM;
                    MY_REF_LINE := i.PO_LINE;
                    MY_MOVE_FLAG := ' ';
                    MY_ASSEM := ASSEM_ITEM;
                    MY_ASSEM_REVISION := ASSEM_REV;
                    MY_LLC := LPAD(TO_CHAR(PB.LLC),3,'0');
                    IF MY_ORD_QTY > 0 THEN
                      MY_PQX := 'Q' ;
                    ELSE
                      MY_PQX := 'N';
                    END IF;
                    NEXT_DET_SEQ ;
                    MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                    IF MY_MODULE = 'MPS' AND PB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                      MY_MPS_TYPE := 'CPO';
                    END IF;
                    MY_SCHED_CODE := ' ';
                    MY_RTNG_USED  := ' ';
                    MY_START_DATE := NULL;
                    MY_WO_ORD_QTY := 0;
                    g_extra_pegged_demand_qty := 0; -- PRD 1026
                    Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'POB',MY_CCN,MY_MPS_TYPE,MY_CYCLE,i.PUR_CCN,MY_MAS_LOC,
                      i.PO_NUM,i.PO_LINE,PB.MSORGBOM_USEQ,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                      MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,MY_PROC_SEQ ,g_cpo_for_incr,
                      g_extra_pegged_demand_qty ) ;
                    IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN
                      MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
                    END IF; -- end PRD 1026
                    IF MY_MPS_TYPE != 'CPO' THEN
                        MRGENU_ADD_HDR_COMP(MY_LLC,PB.COMP_ITEM,PB.COMP_REV,PB.POB_FINAL_QTY,MY_DUE_DATE);
                    END IF;
                    MRGENU_ADD_NET_DET;
                  END IF; -- Module
                  /* ********* RESTORE PARENT INFORMATION ********* */
                  MY_ITEM            := ASSEM_ITEM;
                  MY_REVISION        := ASSEM_REV;
                  MY_LLC             := ASSEM_LLC;
                  MY_NET_SEQ         := ASSEM_NET_SEQ;
                  MY_PQX             := ASSEM_PQX;
                  MY_MPS_TYPE        := ASSEM_TYPE;
                END LOOP;-- PoorgBOM_CUR cursor
          END IF; -- Move flag
      END IF; -- Mat Supply
      g_net_det_allow_substitute := ' '; -- PRD 1026
      g_sub_bom_useq             := ' ';
      g_sub_priority_asc         := ' ';
  END LOOP;
/* ********* RESTORE PARENT INFORMATION ********* */
MY_ITEM := ASSEM_ITEM ;
MY_REVISION := ASSEM_REV;
MY_LLC  := ASSEM_LLC;
MY_NET_SEQ := ASSEM_NET_SEQ;
MY_PQX     := ASSEM_PQX;
MY_MPS_TYPE := ASSEM_TYPE;
--MRD 772
g_wc := g_4_null;
g_location := g_4_null;
g_net_det_allow_substitute := ' '; -- PRD 1026
g_sub_bom_useq             := ' ';
g_sub_priority_asc         := ' ';
END MRGENU_PO;
/*
***********************************************
       PROCESS PURCHASE REQUISITIONS
***********************************************
*/

PROCEDURE MRGENU_PR IS
CURSOR PR_CUR(p_date_set VARCHAR2 ) IS SELECT PRM.PR_NUM,PRM.PR_LINE,
--       NVL(DECODE(p_date_set,'1',pd.sched_date, '2', b.plan_sched_date, '3' ,b.firm_sched_date,
--            '4',b.prom_sched_date,pd.sched_date),pd.sched_date)
            pd.sched_date,
--       NVL(DECODE(p_date_set,'1',pd.sched_time, '2', b.plan_sched_time, '3' ,b.firm_sched_time,
--            '4',b.prom_sched_time,pd.sched_time),pd.sched_time)
            pd.sched_time,
      ROUND((PD.QTY - PD.CONV_QTY) * PRM.PR_UM_SCALAR,4) PR_FINAL_QTY,
     PD.MRP_MOVABLE,PR.DEMAND_SOURCE,ROUND(PD.QTY * PRM.PR_UM_SCALAR,4) LINE_QTY
     ,PR.WC,NVL(mat_supply,g_4_null) mat_supply -- MRD 772
     FROM PR_MRP PRM,PR_DEL PD,PR
--     ,prdeladd b
     WHERE
       (PRM.CCN = MY_CCN)                           AND
       (PRM.MAS_LOC = MY_MAS_LOC)                   AND
       (PRM.ITEM = MY_ITEM)                         AND
       (PRM.REVISION = MY_REVISION)                 AND
       (PRM.CCN = PD.CCN)                           AND
       (PRM.PR_NUM = PD.PR_NUM)                     AND
       (PRM.PR_LINE = PD.PR_LINE)                   AND
--       (NVL(DECODE(p_date_set,'1',pd.sched_date, '2', b.plan_sched_date, '3' ,b.firm_sched_date,
--            '4',b.prom_sched_date,pd.sched_date),pd.sched_date) <= MY_PLAN_THRU_DATE) AND
        (pd.sched_date <= MY_PLAN_THRU_DATE) AND
       ((PD.QTY - PD.CONV_QTY) > 0)AND
        (PR.CCN = PD.CCN) AND
        (PR.PR_NUM = PD.PR_NUM) AND
        (PR.PR_LINE = PD.PR_LINE) AND
        (NVL(PR.PRP,'N') != 'Y')
--        AND
--        (b.ccn    = pd.ccn ) AND
--        (b.pr_num = pd.pr_num) AND
--        (b.pr_line = pd.pr_line) AND
--        (b.pr_del_num = pd.pr_del_num)
    ORDER BY
       PD.CCN,PD.PR_NUM,PD.PR_LINE,PD.SCHED_DATE,PD.PR_DEL_NUM;

CURSOR BOM_CUR(STDATE DATE) IS
          SELECT  BOM.COMP_ITEM,BOM.COMP_REV,BOM.COMP_QTY,BOM.COMP_SHRINK_PCT,BOM.LTO,
                  ITM.MASTSCHED,ITM.LLC,ITM.PLANNED
         FROM BOM,ITEM_CCN ITM
         WHERE
         (BOM.CCN = MY_CCN)              AND
         (BOM.BCR_TYPE = 'CUR')           AND
          (BOM.ITEM = MY_ITEM)            AND
         (BOM.REVISION = MY_REVISION)    AND
         (BOM.BCR_ALT = ' ')             AND
         (ITM.CCN = BOM.CCN)             AND
         (ITM.ITEM = BOM.COMP_ITEM)      AND
         (ITM.REVISION = BOM.COMP_REV)   AND
         ((BOM.EFFBEG IS NULL) OR (STDATE >= BOM.EFFBEG))          AND
         (BOM.COMP_QTY != 0)              AND
          (BOM.ALT_COMP = ' ')            AND
         (BOM.EFFEND IS NULL OR STDATE <= BOM.EFFEND) AND
           (BOM.SUPPLY_ITEM_FLAG = 'Y') AND
          (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
          (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY BOM.COMP_ITEM,BOM.COMP_REV,BOM.BOM_USEQ ;

ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
ASSEM_REV       ITEM_CCN.REVISION%TYPE;
ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
ASSEM_PQX       NET_DET.PQX%TYPE;
ASSEM_TYPE     NET_DET.MPS_TYPE%TYPE;

LV_START_DATE   DATE;
LV_LT                   NUMBER;
--MRD 772
assem_mas_loc_type     VARCHAR2(1);
v_found      BOOLEAN  := FALSE;
v_row        MRENTALC%ROWTYPE ;
assem_planning_by_entity VARCHAR2(1); --PRD 32517 no change required for the procedure MRGENU_PR

v_date_set   VARCHAR2(1); -- PRD 1026
lv_start_time   pr_del.sched_time%TYPE;

BEGIN
/* ********** SAVE PARENT INFORMATION ********* */
ASSEM_ITEM := MY_ITEM;
ASSEM_REV  := MY_REVISION;
ASSEM_LLC  := MY_LLC;
ASSEM_NET_SEQ := MY_NET_SEQ;
ASSEM_PQX     := MY_PQX;
ASSEM_TYPE    := MY_MPS_TYPE;
assem_mas_loc_type := g_mas_loc_type;
assem_planning_by_entity := g_by_entity;
BEGIN
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'PR' ;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END;

 FOR I IN PR_CUR(v_date_set)
 LOOP
    MY_ITEM            := ASSEM_ITEM;
    MY_REVISION        := ASSEM_REV;
    MY_LLC             := ASSEM_LLC;
    MY_NET_SEQ         := ASSEM_NET_SEQ;
    MY_PQX             := ASSEM_PQX;
    MY_MPS_TYPE        := ASSEM_TYPE;
    MY_ORD_QTY         := I.PR_FINAL_QTY;
    MY_DOCK_DEL_DATE   := I.SCHED_DATE;
    MY_DUE_DATE        := MRGENU_DUE_DATE;
    MY_SOURCE          := 'PR';
    MY_REFERENCE       := I.PR_NUM;
    MY_REF_LINE        := I.PR_LINE;
    MY_MOVE_FLAG       := I.MRP_MOVABLE;
    MY_DATA_FOR_PO     := 'Y';
    assem_mas_loc_type := g_mas_loc_type;
    g_by_entity := assem_planning_by_entity ;



    IF NVL(I.DEMAND_SOURCE,' ') != ' ' THEN
       GV_PEGGED_FLAG := 'Y';
    ELSE
       GV_PEGGED_FLAG := 'N';
    END IF;
    --MRD 772
    g_wc := g_4_null;-- Supply
    g_location := g_4_null;
    MRGENU_MRGENREP;
    MRGENU_ADD_NET_DET;
    g_wc := i.WC ;

-- jni 02/19/2001 - mrd 257

   IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
      mrgenu_past_exc;
   END IF;

-- end

/* ********** PROCESS ENG. BOM FOR MATERIAL SUPPLY ITEMS ****************** */
    IF i.MAT_SUPPLY = 'Y' THEN
                 IF I.SCHED_DATE = TO_DATE('10142073','MMDDYYYY') OR I.SCHED_DATE = TO_DATE('01011800','MMDDYYYY') THEN
                        LV_START_DATE := I.SCHED_DATE;
                ELSE
                    v_found := FALSE;
                    IF g_wc != g_4_null THEN
                       v_found := get_mrentalc_row(my_ccn,my_mas_loc,my_item,my_revision,i.sched_date,g_wc,v_row);
                    END IF;
                    IF v_found THEN
                        lv_lt := v_row.lead_time;
                    ELSE
                        LV_LT := GV_FIX_LT + (GV_VAR_LT * I.LINE_QTY);
                        MY_LT_IN_HRS  := MY_VAR_LT_IN_HRS; -- PRD 1026
                        my_due_time   := i.sched_time;
                    END IF;
                    LV_LT := CEIL(LV_LT);
                    IF LV_LT > 0 THEN
                        LV_LT := LV_LT - 1;
                    END IF;
--                    LV_START_DATE := Cal_Date(MY_CCN,I.SCHED_DATE, - LV_LT,MY_WRKD_TYPE);  23448soln
            U_Cal_Lt(my_ccn, ' ',my_wrkd_type,i.sched_date,my_due_time,lv_start_date,my_due_time,lv_lt,my_lt_in_hrs,
              0,' ',0,' ',0, ' ', ' ','Y')  ;

                    LV_START_DATE := NVL(LV_START_DATE,TO_DATE('01011800','MMDDYYYY'));
                    LV_START_DATE := GREATEST(LV_START_DATE,TO_DATE('01011800','MMDDYYYY'));
                    lv_start_time := my_due_time; -- PRD 1026
                END IF;

         FOR BO IN BOM_CUR(I.SCHED_DATE) LOOP
              IF BO.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(I.PR_NUM) ;
               END IF;
             MY_ITEM := BO.COMP_ITEM;
             MY_REVISION := BO.COMP_REV;
             --MRD 772
             BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM ITCCNADD
               WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
             END;

             BEGIN
             SELECT location  INTO g_location FROM MRENTITY
             WHERE CCN = my_ccn AND
                   WC = i.WC;
            EXCEPTION WHEN NO_DATA_FOUND THEN
             g_location := ' ';
            END ;

             g_mas_loc_type  := get_mas_loc_type;
             MY_ORD_QTY := ROUND((I.PR_FINAL_QTY * BO.COMP_QTY) /
                                    (1 - (BO.COMP_SHRINK_PCT / 100)),4);
              MY_DOCK_DEL_DATE := NULL;
                 IF LV_START_DATE = TO_DATE('10142073','MMDDYYYY') OR I.SCHED_DATE = TO_DATE('01011800','MMDDYYYY') THEN
                        MY_DUE_DATE := LV_START_DATE;
                ELSE
                        MY_DUE_DATE := BOM_DUE_DATE(LV_START_DATE,BO.LTO);
                END IF;
             MY_SOURCE := 'PRB';
              IF MY_MODULE != 'MRP' OR BO.MASTSCHED != 'Y' THEN
                 MY_REFERENCE := I.PR_NUM;
                 MY_REF_LINE := I.PR_LINE;
                 MY_MOVE_FLAG := ' ';
                  MY_ASSEM := ASSEM_ITEM;
                 MY_ASSEM_REVISION := ASSEM_REV;
                 MY_LLC := LPAD(TO_CHAR(BO.LLC),3,'0');
                  IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
                 ELSE
                    MY_PQX := 'N';
                  END IF;
                 NEXT_DET_SEQ ;
                 MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                 IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                   MY_MPS_TYPE := 'CPO';
                 END IF;
                 MY_SCHED_CODE := ' ';
                 MY_RTNG_USED  := ' ';
                 MY_START_DATE := NULL;
                  MY_WO_ORD_QTY := 0;
                 MRGENU_ADD_NET_DET;
                 IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,BO.COMP_ITEM,BO.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                  END IF;
             END IF;
/* ********* RESTORE PARENT INFORMATION ********* */
             MY_ITEM            := ASSEM_ITEM;
             MY_REVISION        := ASSEM_REV;
              MY_LLC             := ASSEM_LLC;
              MY_NET_SEQ         := ASSEM_NET_SEQ;
              MY_PQX             := ASSEM_PQX;
              MY_MPS_TYPE        := ASSEM_TYPE;
              g_mas_loc_type     := assem_mas_loc_type;
              g_by_entity := assem_planning_by_entity ;
          END LOOP;
    END IF;
END LOOP;
/* ********* RESTORE PARENT INFORMATION ********* */
MY_ITEM := ASSEM_ITEM ;
MY_REVISION := ASSEM_REV;
MY_LLC  := ASSEM_LLC;
MY_NET_SEQ := ASSEM_NET_SEQ;
MY_PQX     := ASSEM_PQX;
MY_MPS_TYPE := ASSEM_TYPE;
g_mas_loc_type     := assem_mas_loc_type;

--MRD 772
g_location := g_4_null;
g_wc := g_4_null;
g_by_entity := assem_planning_by_entity;
END MRGENU_PR;

/*
*************************************************
     PROCESS CONTRACT ORDERS
**************************************************
*/
PROCEDURE MRGENU_CO IS
CURSOR CO_CUR IS SELECT CO.CO_NUM,CO.CO_LINE,CD.CO_DEL_SCHED_DATE,
--   ROUND((CD.QTY - CD.REC_QTY) * CO.CO_UM_SCALAR,4) CO_FINAL_QTY,
   ROUND((CD.QTY - CD.REC_QTY - CD.CONSIGN_QTY) * CO.CO_UM_SCALAR,4) CO_FINAL_QTY, -- added consign_qty for prd1106
   CD.MRP_MOVABLE
   FROM CO_MRP CO,CO_DEL CD
   WHERE
      (CO.CCN = MY_CCN)                                    AND
      (CO.MAS_LOC = MY_MAS_LOC)                            AND
      (CO.ITEM = MY_ITEM)                                  AND
      (CO.REVISION = MY_REVISION)                          AND
      (CO.PUR_CCN = CD.PUR_CCN)                            AND
      (CO.CO_NUM = CD.CO_NUM)                              AND
      (CO.CO_LINE = CD.CO_LINE)                            AND
      (CD.DEL_TYPE = 'C')                                  AND
      (CD.CO_DEL_SCHED_DATE <= CO.CO_CUR_FIRM_FENCE_DATE)  AND
      (CD.CO_DEL_SCHED_DATE <= MY_PLAN_THRU_DATE)          AND
--    ((CD.QTY - CD.REC_QTY) > 0)
      ((CD.QTY - CD.REC_QTY - CD.CONSIGN_QTY) > 0)   -- added consign_qty for prd1106
   ORDER BY
      CD.PUR_CCN,CD.CO_NUM,CD.CO_LINE,CD.CO_DEL_SCHED_DATE;

BEGIN

   FOR I IN CO_CUR LOOP
      MY_ORD_QTY         := I.CO_FINAL_QTY;
      MY_DOCK_DEL_DATE   := I.CO_DEL_SCHED_DATE;
      MY_DUE_DATE       := MRGENU_DUE_DATE;
      MY_SOURCE          := 'CO';
      MY_REFERENCE       := I.CO_NUM;
      MY_REF_LINE        := I.CO_LINE;
      MY_MOVE_FLAG       := I.MRP_MOVABLE;
      MY_DATA_FOR_PO     := 'Y';
      MRGENU_MRGENREP;
      MRGENU_ADD_NET_DET;

-- jni 02/19/2001 - mrd 257

      IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
         mrgenu_past_exc;
      END IF;

-- end

END LOOP;

END MRGENU_CO;

/*
*************************************************
     PROCESS SUPPLIER RELEASES
**************************************************
*/
PROCEDURE MRGENU_SR  IS

CURSOR SR_LIN_CUR  IS SELECT

C.DIS_ORDER_QTY,C.DIS_REC_QTY,C.VRCO_NUM,C.VRCO_LINE,C.MRP_MOVABLE,C.REQD_FROM_DATE,
C.PUR_CCN,C.SUPPLIER,C.PUR_LOC,C.VR_NUM,C.VR_LINE,
DECODE(NVL(A.UM_SCALAR,0),0,1,A.UM_SCALAR) UM_SCALAR

FROM
VRCO_LIN A,VRCO_HDR B,VR_LIN C
WHERE
A.CCN = MY_CCN AND
A.MAS_LOC = MY_MAS_LOC AND
A.ITEM = MY_ITEM AND
A.REVISION = MY_REVISION AND
A.MRP_NETTABLE = 'Y' AND
B.PUR_CCN = A.PUR_CCN AND B.VRCO_NUM = A.VRCO_NUM AND B.LIVE = 'Y' AND
C.PUR_CCN = A.PUR_CCN AND C.VRCO_NUM = A.VRCO_NUM AND C.VRCO_LINE = A.VRCO_LINE AND
C.STATUS NOT IN ('REVISED','CLOSED','CANCEL') AND
 NVL(C.RELEASE_OR_FORECAST,' ') = 'R' AND
(C.REQD_FROM_DATE <= MY_PLAN_THRU_DATE) AND
(C.DIS_ORDER_QTY - C.DIS_REC_QTY > 0);

LV_QTY          NUMBER;
LV_TOTAL_QTY    NUMBER;
LV_ADJ_QTY      NUMBER;


BEGIN

   FOR I IN SR_LIN_CUR
   LOOP

      LV_TOTAL_QTY := I.DIS_ORDER_QTY - I.DIS_REC_QTY;
      IF LV_TOTAL_QTY > 0 THEN
         MY_ORD_QTY         := ROUND(LV_TOTAL_QTY * I.UM_SCALAR,4);
         MY_DOCK_DEL_DATE   := I.REQD_FROM_DATE;
         MY_DUE_DATE        := MRGENU_DUE_DATE;
         MY_SOURCE          := 'SRR';
         MY_REFERENCE       := I.VRCO_NUM;
         MY_REF_LINE        := I.VRCO_LINE;
         MY_MOVE_FLAG       := I.MRP_MOVABLE;
         MY_DATA_FOR_PO     := 'Y';
         GV_PEGGED_FLAG     := ' ';
         MRGENU_MRGENREP;
         MRGENU_ADD_NET_DET;

-- jni 02/19/2001 - mrd 257

         IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
            mrgenu_past_exc;
         END IF;

-- end
      END IF;

   END LOOP;


END MRGENU_SR;


/*
****************************************************
    FOR MRP RUN PROCESS CPO DEMANDS CREATED BY MPS
****************************************************
*/
PROCEDURE MRGENU_MPS_CPO
IS
  CURSOR MPS_CPO_CUR IS
    SELECT *
    FROM NET_DET
    WHERE (CCN = MY_CCN)
      AND (MPS_TYPE = 'CPO')
      AND (MRP_CYCLE_ID = MY_MPS_CYCLE)
      AND (MRP_LLC_HDR = '999')
      AND (MRP_LLC = MY_LLC)
      AND (ITEM = MY_ITEM)
      AND (REVISION = MY_REVISION)
      -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
      AND (my_module = 'MPS' OR (my_module = 'MRP' AND user_alpha1 = g_budget_group))
      -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
      AND ((DOCK_DEL_DATE IS NULL) OR (DOCK_DEL_DATE <= MY_PLAN_THRU_DATE))
ORDER BY MRP_NET_SEQ;
-- MRD 835
v_old_mas_loc MAS_LOC.MAS_LOC%TYPE:= ' ';
BEGIN
FOR MPS_CPO IN MPS_CPO_CUR LOOP
 NEXT_DET_SEQ ;
 MY_HDR_LAST_SEQ := MY_HDR_LAST_SEQ + 1;
 MY_NET_SEQ      := TO_CHAR(MY_LAST_NET_SEQ);
  MY_NET_SEQ      := LPAD(MY_NET_SEQ,g_seq_len);
 IF MPS_CPO.ORD_QTY < 0 THEN
    MY_PQX := 'N';
      -- MY_ON_ORD_QTY := MY_ON_ORD_QTY - MPS_CPO.ORD_QTY;
 ELSE
  MY_PQX := MPS_CPO.PQX;
    --MRD 835
    IF v_old_mas_loc != mps_cpo.MAS_LOC THEN
      v_old_mas_loc := mps_cpo.MAS_LOC;
      set_dem_fence(mps_cpo.MAS_LOC);
    END IF;
    IF MY_FOR_DEM = 'Y' AND MPS_CPO.DUE_DATE >= my_dem_fence THEN
      MY_REQ_QTY := MY_REQ_QTY + MY_ORD_QTY;
         -- MRD 772
        --IF g_by_entity = 'Y' THEN
        if g_ml_attrib_or_entity = 'Y'  then -- PRD 32517
          g_req_qty_arr(g_mas_loc_index) :=  g_req_qty_arr(g_mas_loc_index) + my_ord_qty;
        END IF;
  END IF;
 END IF;
 INSERT INTO NET_DET(
    CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION,MRP_NET_SEQ,DUE_DATE,
   PQX,SOURCE,REFERENCE,REF_LINE,MAS_LOC,MOVE_FLAG,ORD_QTY,DOCK_DEL_DATE,NEXT_ASSEM,
   NET_AVAIL_QTY,CPO_IS_CONVERTED,RTNG_USED,SCHED_CODE,WO_ORD_QTY,NEXT_ASSEM_REVISION,
   START_DATE,CPO_CONV_DATE,CPO_CONV_QTY,CPO_CONV_DOCK_DEL_DATE,CPO_CONV_OPERATOR_ID,
    ORDER_TYPE,ORDER_NUM,ORDER_LINE,RP_SCHED,CPO_CONV_TIME,DUE_ADATE,WC,aps_dates_sync,mas_loc_type,ent_net_avail_qty,pegged-- MRD 772
    ,due_time,order_date,order_time,-- PRD 1026
    allow_substitute,sub_bom_useq,sub_priority_asc,location
    ,sub_exc_grp,sub_excl_grp) -- 24444soln
 VALUES(
   MY_CCN,MY_MPS_TYPE,MY_CYCLE,MPS_CPO.MRP_LLC_HDR,MPS_CPO.MRP_LLC,MPS_CPO.ITEM,
   MPS_CPO.REVISION,MY_NET_SEQ,MPS_CPO.DUE_DATE,MY_PQX,'MPS',MPS_CPO.REFERENCE,
    MPS_CPO.REF_LINE,MPS_CPO.MAS_LOC,MPS_CPO.MOVE_FLAG,MPS_CPO.ORD_QTY,MPS_CPO.DOCK_DEL_DATE,
   MPS_CPO.NEXT_ASSEM,MPS_CPO.NET_AVAIL_QTY,MPS_CPO.CPO_IS_CONVERTED,MPS_CPO.RTNG_USED,
    MPS_CPO.SCHED_CODE,MPS_CPO.WO_ORD_QTY,MPS_CPO.NEXT_ASSEM_REVISION,MPS_CPO.START_DATE,
   MPS_CPO.CPO_CONV_DATE,MPS_CPO.CPO_CONV_QTY,MPS_CPO.CPO_CONV_DOCK_DEL_DATE,
    MPS_CPO.CPO_CONV_OPERATOR_ID,MPS_CPO.ORDER_TYPE,MPS_CPO.ORDER_NUM,MPS_CPO.ORDER_LINE,
   MPS_CPO.RP_SCHED,MPS_CPO.CPO_CONV_TIME,MPS_CPO.DUE_ADATE, mps_cpo.WC,g_aps_dates_sync,
   g_mas_loc_type,0,mps_cpo.pegged
   ,DECODE(g_plan_at_hour,'Y',mps_cpo.due_time,g_low_time),mps_cpo.due_date,mps_cpo.due_time -- PRD 1026
   ,DECODE(g_cyc_substitute,'Y',mps_cpo.allow_substitute,' ')
   ,mps_cpo.sub_bom_useq,mps_cpo.sub_priority_asc,mps_cpo.location
   ,mps_cpo.sub_exc_grp,mps_cpo.sub_excl_grp);  --24444soln
END LOOP;
END MRGENU_MPS_CPO;

/*****************************************************
    PROCESS DEMANDS CREATED BY PRP
*****************************************************/
PROCEDURE MRGENU_PRP
IS
CURSOR PRP_CUR IS
SELECT * FROM PRP_MPS
WHERE
 (CCN = MY_CCN)                AND
 (PRP_QUEUE_TYPE = GV_PRP_TYPE) AND
 (PRP_QUEUE_ID = GV_PRP_QUEUE) AND
 (ITEM = MY_ITEM)              AND
 (REVISION = MY_REVISION)      AND
 ((DUE_DATE IS NULL) OR (DUE_DATE <= MY_PLAN_THRU_DATE))
ORDER BY PRP_MPS_SEQ;

LV_PEG_CCN              CCN.CCN%TYPE;
LV_SAVE_MAS_LOC MAS_LOC.MAS_LOC%TYPE;
LV_PEG_USEQ             VARCHAR2(5);
--MRD 835
v_old_mas_loc MAS_LOC.MAS_LOC%TYPE;


BEGIN
/* INITIALIZE VARIABLES NOT APPLICABLE FOR PRP DEMANDS */
MY_MOVE_FLAG      := ' ';
MY_DOCK_DEL_DATE  := NULL;
MY_SCHED_CODE     := ' ';
MY_RTNG_USED      := ' ';
MY_START_DATE     := NULL;
MY_WO_ORD_QTY     := 0;
MY_ASSEM          := ' ';
MY_ASSEM_REVISION := ' ';
/* END INITIALIZATION*/

LV_SAVE_MAS_LOC := MY_MAS_LOC;

MY_SOURCE := 'PRP';

FOR PRP_INDEX IN PRP_CUR

LOOP

         NEXT_DET_SEQ ;
         MY_HDR_LAST_SEQ:= MY_HDR_LAST_SEQ + 1;
         MY_NET_SEQ     := TO_CHAR(MY_LAST_NET_SEQ);
         MY_NET_SEQ     := LPAD(MY_NET_SEQ,g_seq_len);
         MY_ORD_QTY   := PRP_INDEX.REQUIRED_QTY;
         MY_DUE_DATE  := PRP_INDEX.DUE_DATE;

         IF MY_ORD_QTY < 0 THEN
                MY_PQX  := 'N';
         ELSE
           MY_PQX := 'Q';
         END IF;
        BEGIN
         MY_MAS_LOC     := ' ';
         MY_REFERENCE   := ' ';
         MY_REF_LINE    := ' ';
         LV_PEG_CCN     := ' ';
         LV_PEG_USEQ    := ' ';

         IF PRP_INDEX.DEMAND_SOURCE = 'WOB' THEN
                LV_PEG_CCN := MY_CCN;
                SELECT MAS_LOC,WO_NUM,WO_LINE,WO_BOM_USEQ
                INTO   MY_MAS_LOC,MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPWO
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

         IF PRP_INDEX.DEMAND_SOURCE = 'POB' THEN
                MY_MAS_LOC := NVL(PRP_INDEX.MAS_LOC,' ');
                SELECT PUR_CCN,PO_NUM,PO_LINE,MS_POBOM_USEQ
                INTO   LV_PEG_CCN,MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPPO
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

           IF PRP_INDEX.DEMAND_SOURCE = 'PRBM' THEN
                LV_PEG_CCN := MY_CCN;
                MY_MAS_LOC := NVL(PRP_INDEX.MAS_LOC,' ');
                SELECT PR_NUM,PR_LINE,BOM_USEQ
                INTO   MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPPR
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

         IF PRP_INDEX.DEMAND_SOURCE = 'SWOB' THEN
                LV_PEG_CCN := MY_CCN;
                SELECT MAS_LOC,SWO_NUM,SWO_LINE,SWO_BOM_USEQ
                INTO   MY_MAS_LOC,MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPSWO
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

         IF PRP_INDEX.DEMAND_SOURCE = 'IMBM' THEN
                LV_PEG_CCN := MY_CCN;
                SELECT MAS_LOC,IO_NUM,IMLN_LINE,IMLNBOM_USEQ
                INTO   MY_MAS_LOC,MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPIMBM
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

         IF PRP_INDEX.DEMAND_SOURCE = 'IMMT' THEN
                LV_PEG_CCN := MY_CCN;
                SELECT MAS_LOC,IO_NUM,IMLN_LINE,IMMT_LINE
                INTO   MY_MAS_LOC,MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ
                FROM PPMPIMMT
                WHERE
                (CCN = PRP_INDEX.CCN)     AND
                (PRP_QUEUE_TYPE = PRP_INDEX.PRP_QUEUE_TYPE) AND
                (PRP_QUEUE_ID = PRP_INDEX.PRP_QUEUE_ID)  AND
                (PRP_MPS_SEQ  = PRP_INDEX.PRP_MPS_SEQ);
         END IF;

        EXCEPTION
                WHEN NO_DATA_FOUND THEN NULL;
        END;

          g_extra_pegged_demand_qty := 0;
          Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,PRP_INDEX.DEMAND_SOURCE,MY_CCN,MY_MPS_TYPE,MY_CYCLE,LV_PEG_CCN,MY_MAS_LOC,
                        MY_REFERENCE,MY_REF_LINE,LV_PEG_USEQ,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                        MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,MY_PROC_SEQ,g_cpo_for_incr,g_extra_pegged_demand_qty) ;
          IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN
            MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
          END IF;
          IF NVL(GV_PEGGED_FLAG,'N') != 'Y' THEN
            IF MY_PQX = 'N' THEN
              -- MY_ON_ORD_QTY := MY_ON_ORD_QTY - MY_ORD_QTY;
              NULL;
            ELSE
                --MRD 835
              IF v_old_mas_loc != my_mas_loc THEN
                v_old_mas_loc := my_mas_loc;
                set_dem_fence(my_mas_loc);
              END IF;
              IF MY_FOR_DEM = 'Y' AND MY_DUE_DATE >= MY_DEM_FENCE THEN
                MY_REQ_QTY := MY_REQ_QTY + MY_ORD_QTY;
                -- MRD 772
                --IF g_by_entity = 'Y' THEN
                if g_ml_attrib_or_entity = 'Y'  then -- PRD 32517
                  g_req_qty_arr(g_mas_loc_index) :=  g_req_qty_arr(g_mas_loc_index) + my_ord_qty;
                END IF;
              END IF;
            END IF;
          END IF;
          MRGENU_ADD_NET_DET;
          IF NVL(g_extra_pegged_demand_qty,0)  > 0 AND NVL(g_cpo_for_incr,' ') = 'Y' THEN
            NEXT_DET_SEQ ;
            MY_HDR_LAST_SEQ:= MY_HDR_LAST_SEQ + 1;
            MY_NET_SEQ     := TO_CHAR(MY_LAST_NET_SEQ);
            MY_NET_SEQ     := LPAD(MY_NET_SEQ,g_seq_len);
            MY_ORD_QTY := g_extra_pegged_demand_qty;
            MY_PQX := 'Q';
            MRGENU_ADD_NET_DET;
          END IF;
        END LOOP;

        MY_MAS_LOC := LV_SAVE_MAS_LOC;

END MRGENU_PRP;
/*
*******************************************
           PROCESS WORK ORDERS
*******************************************
*/

PROCEDURE MRGENU_WO IS
ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
ASSEM_REV       ITEM_CCN.REVISION%TYPE;
ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
ASSEM_PQX       NET_DET.PQX%TYPE;
ASSEM_TYPE     NET_DET.MPS_TYPE%TYPE;
--MRD 772
assem_mas_loc_type   VARCHAR2(1);
assem_planning_by_entity VARCHAR2(1); --PRD 32517 should be ok for MRGENU_WO
v_date_set    VARCHAR2(1);-- PRD 1026


CURSOR PWOMRP_CUR(p_date_set VARCHAR2 )IS
  SELECT  PWO.WO_NUM,PWO.WO_LINE,
      NVL(DECODE(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date, -- PRD 1026
                '3', a.firm_inv_start_date,'4',a.prom_inv_start_date,
                      a.reqd_inv_start_date),a.reqd_inv_start_date) start_date,
      NVL(trim(DECODE(p_date_set,'1',a.reqd_inv_start_time, '2',a.plan_inv_start_time,
                '3', a.firm_inv_start_time,'4',a.prom_inv_start_time,
                      a.reqd_inv_start_time)),a.reqd_inv_start_time) start_time,
      NVL(DECODE(p_date_set,'1',wo.due_date, '2',a.plan_due_date,
                '3',a.firm_due_date, '4',a.prom_due_date,
                      wo.due_date),wo.due_date) due_date,
      NVL(trim(DECODE(p_date_set,'1',wo.due_time, '2',a.plan_due_time,
                '3',a.firm_due_time, '4',a.prom_due_time,
                      wo.due_time)), wo.due_time) due_time,
      (WO.ORD_QTY - WO.SCRAP_QTY - WO.COMPLETE_QTY) WO_FINAL_QTY,
      WO.ORD_QTY,WO.RTNG_USED,WO.BOM_USED,WO.SCHED_CODE,
      WO.MOVABLE,WO.DEMAND_SOURCE,WO.WC,WO.location,WO.aps_dates_sync
      ,DECODE(NVL(wo.comp_sub_method,' '),' ',' ','Y') allow_substitute --PRD 1026
      ,NVL(wo.line_subpr_asc,'Y')  subpr_asc,wo.line_sub_exc_grp        --PRD 1026
FROM p_womrp pwo,wo ,woadd a
WHERE
       (PWO.CCN = MY_CCN)                  AND
       (PWO.MAS_LOC = MY_MAS_LOC)          AND
       (PWO.ITEM = MY_ITEM)                AND
       (PWO.REVISION = MY_REVISION)        AND
       (WO.CCN = PWO.CCN)                  AND
       (WO.MAS_LOC = PWO.MAS_LOC)          AND
       (WO.WO_NUM = PWO.WO_NUM)            AND
       (WO.WO_LINE = PWO.WO_LINE)          AND
       (NVL(WO.PRP,'N') != 'Y')            AND
       (WO.MFG_CLOSE_DATE IS NULL)         AND
       (WO.NETTABLE = 'Y')                 AND
       ((WO.ORD_QTY - WO.SCRAP_QTY - WO.COMPLETE_QTY) > 0) AND
       (WO.CCN = a.CCN)                    AND -- PRD 1026
       (WO.MAS_LOC = a.MAS_LOC)            AND
       (WO.WO_NUM = a.WO_NUM)              AND
       (WO.WO_LINE = a.WO_LINE)            AND
       ((NVL(DECODE(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date, '3',
            a.firm_inv_start_date,'4',a.prom_inv_start_date,a.reqd_inv_start_date),a.reqd_inv_start_date) IS NULL)
            OR (NVL(DECODE(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date, '3',
            a.firm_inv_start_date,'4',a.prom_inv_start_date,a.reqd_inv_start_date),a.reqd_inv_start_date)
              <= MY_PLAN_THRU_DATE))
       ORDER BY WO.WO_NUM,WO.WO_LINE ;


/*
**************************************************
   WO_BOM CURSOR (GETS WO AND LINE FROM PARENT)
**************************************************
*/
CURSOR WOBOM_CUR(WBWO_NUM VARCHAR2,WBWO_LINE VARCHAR2) IS
       SELECT  WOB.ITEM,WOB.REVISION,(WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) WOB_FINAL_QTY,
               WOB.BOM_LTO,ITM.MASTSCHED,ITM.LLC,ITM.PLANNED,WOB.WO_BOM_USEQ,ITM.STOCK_UM,WOB.PICK_DATE  --12869soln
       FROM WO_BOM WOB,ITEM_CCN ITM
       WHERE
        (WOB.CCN = MY_CCN)               AND
       (WOB.MAS_LOC = MY_MAS_LOC)        AND
       (WOB.WO_NUM = WBWO_NUM)           AND
       (WOB.WO_LINE = WBWO_LINE)         AND
       (NVL(WOB.PRP,'N') != 'Y')         AND
       (WOB.REQD_QTY <> 0)               AND
       (WOB.ALT_COMP = ' ')              AND
       ((WOB.REQD_QTY > 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) > 0)) OR
       (WOB.REQD_QTY < 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) < 0)) )     AND
       (ITM.CCN = WOB.CCN)               AND
       (ITM.ITEM = WOB.ITEM)             AND
       (ITM.REVISION = WOB.REVISION)     AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY  WOB.ITEM,WOB.REVISION,WOB.WO_BOM_USEQ ;

-- PRD 1026

CURSOR WOORGBOM_CUR(WBWO_NUM VARCHAR2,WBWO_LINE VARCHAR2) IS
       SELECT  WOB.ITEM,WOB.REVISION,(WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) WOB_FINAL_QTY,
               WOB.BOM_LTO,ITM.MASTSCHED,ITM.LLC,ITM.PLANNED,WOB.WOORGBOM_USEQ,ITM.STOCK_UM
       FROM WOORGBOM WOB,ITEM_CCN ITM
       WHERE
        (WOB.CCN = MY_CCN)                AND
       (WOB.MAS_LOC = MY_MAS_LOC)        AND
       (WOB.WO_NUM = WBWO_NUM)           AND
       (WOB.WO_LINE = WBWO_LINE)         AND
       (NVL(WOB.PRP,'N') != 'Y')             AND
       (WOB.REQD_QTY <> 0)               AND
       (WOB.ALT_COMP = ' ')              AND
       ((WOB.REQD_QTY > 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) > 0)) OR
       (WOB.REQD_QTY < 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) < 0)) )     AND
       (ITM.CCN = WOB.CCN)               AND
       (ITM.ITEM = WOB.ITEM)             AND
       (ITM.REVISION = WOB.REVISION)     AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
       (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
        ORDER BY  WOB.ITEM,WOB.REVISION,WOB.WOORGBOM_USEQ ;

/*
**************************************************
   ENG. BOM CURSOR (GETS WO AND LINE FROM PARENT)
**************************************************
*/
CURSOR BOM_CUR(STDATE DATE) IS -- PRD 1026 sttime not used in cursor?
          SELECT  BOM.COMP_ITEM,BOM.COMP_REV,BOM.COMP_QTY,BOM.COMP_SHRINK_PCT,BOM.LTO,
                  ITM.MASTSCHED,ITM.LLC,ITM.PLANNED
         FROM BOM,ITEM_CCN ITM
         WHERE
         (BOM.CCN = MY_CCN)              AND
         (BOM.BCR_TYPE = 'CUR')           AND
          (BOM.ITEM = MY_ITEM)            AND
         (BOM.REVISION = MY_REVISION)    AND
         (BOM.BCR_ALT = ' ')             AND
         (ITM.CCN = BOM.CCN)             AND
         (ITM.ITEM = BOM.COMP_ITEM)      AND
         (ITM.REVISION = BOM.COMP_REV)   AND
         ((BOM.EFFBEG IS NULL) OR (STDATE >= BOM.EFFBEG))          AND
         (BOM.COMP_QTY != 0)              AND
          (BOM.ALT_COMP = ' ')            AND
         (BOM.EFFEND IS NULL OR STDATE <= BOM.EFFEND) AND
          (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
          (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY BOM.COMP_ITEM,BOM.COMP_REV,BOM.BOM_USEQ ;
BEGIN
/* ********** SAVE PARENT INFORMATION ********* */
ASSEM_ITEM := MY_ITEM;
ASSEM_REV  := MY_REVISION;
ASSEM_LLC  := MY_LLC;
ASSEM_NET_SEQ := MY_NET_SEQ;
ASSEM_PQX     := MY_PQX;
ASSEM_TYPE    := MY_MPS_TYPE;
assem_mas_loc_type := g_mas_loc_type;
assem_planning_by_entity := g_by_entity;

BEGIN
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'WO' ;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END;

FOR PWO IN PWOMRP_CUR(v_date_set)
LOOP
--- Temporary fix for testing only PRD 1026 delete when data fixed
   begin
    if pwo.start_date is null then
      msg('Num:'||PWO.WO_NUM||':line:'||PWO.WO_LINE||':date set:'||v_date_set||':', -100);
      pwo.start_date := nvl(pwo.start_date, g_low_date); --- PRD 1026 delete ASAP
      --raise_application_error(-20001,'Failed by Cheema');
    end if;
    end;

   MY_ITEM            := ASSEM_ITEM;
   MY_REVISION        := ASSEM_REV;
   MY_LLC             := ASSEM_LLC;
   MY_NET_SEQ         := ASSEM_NET_SEQ;
   MY_PQX             := ASSEM_PQX;
   MY_MPS_TYPE        := ASSEM_TYPE;
   MY_ORD_QTY         := PWO.WO_FINAL_QTY;
   MY_DOCK_DEL_DATE   := PWO.DUE_DATE;
   my_dock_del_time   := pwo.due_TIME; -- PRD 1026
   my_due_time        := pwo.due_time; -- PRD 1026
   MY_DUE_DATE        := MRGENU_DUE_DATE;
   MY_SOURCE          := 'WO';
   MY_REFERENCE       := PWO.WO_NUM;
   MY_REF_LINE        := PWO.WO_LINE;
   MY_MOVE_FLAG       := PWO.MOVABLE;
   MY_SCHED_CODE      := PWO.SCHED_CODE;
   MY_RTNG_USED       := PWO.RTNG_USED;
   MY_START_DATE      := PWO.START_DATE; -- PRD 1026
   MY_START_TIME      := PWO.START_TIME;
   assem_mas_loc_type := g_mas_loc_type;
   g_by_entity        := assem_planning_by_entity ;
   g_sub_exc_grp      := g_4_null;

   IF MY_RTNG_USED = 'W' THEN
      MY_WO_ORD_QTY := PWO.WO_FINAL_QTY;
   ELSE
      MY_WO_ORD_QTY := 0;
   END IF;
   IF NVL(PWO.DEMAND_SOURCE,' ') != ' ' THEN
      GV_PEGGED_FLAG := 'Y';
   ELSE
      GV_PEGGED_FLAG := 'N';
   END IF;
   g_aps_dates_sync := pwo.aps_dates_sync;
   MRGENU_MRGENREP;
   MY_ASSEM          := ' ';
   MY_ASSEM_REVISION := ' ';
   -- MRD 772
   g_wc := g_4_null;-- Supply goes to mas_loc
   g_location := g_4_null;
   MRGENU_ADD_NET_DET;
   g_aps_dates_sync := g_4_null;
   g_wc := pwo.WC ; -- Demand(s) for components go to wc/location for the assembly wo
   g_location := pwo.location;

-- jni 02/19/2001 - mrd 257

   IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
      mrgenu_past_exc;
   END IF;

-- end
/******************* PROCESS WO BOM ******** */

-- PRD 1026 subpr_asc is in wo and not in wo_bhdr
   IF g_cyc_substitute = 'Y' AND pwo.allow_substitute = 'Y' AND my_move_flag = 'Y' THEN
      g_net_det_allow_substitute := pwo.allow_substitute ;
      g_sub_priority_asc :=  pwo.subpr_asc ;
      g_sub_exc_grp       := pwo.line_sub_exc_grp;
   ELSE
      g_net_det_allow_substitute := ' ';
      g_sub_bom_useq             := ' ';
      g_sub_priority_asc         := ' ';
   END IF;
   IF PWO.BOM_USED = 'W' THEN
      IF  MY_MOVE_FLAG = ' '  OR g_mfg_iom_flag = ' ' THEN
        FOR WB IN WOBOM_CUR(PWO.WO_NUM,PWO.WO_LINE)
         LOOP
            IF WB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(PWO.WO_NUM) ;
            END IF;
           MY_ITEM := WB.ITEM;
           MY_REVISION := WB.REVISION;
           g_mas_loc_type := get_mas_loc_type;
            BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM ITCCNADD
               WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
           END;
           U_Rescom('WOB',MY_CCN,MY_MAS_LOC,PWO.WO_NUM,PWO.WO_LINE,WB.WO_BOM_USEQ,GV_RESV_FLAG,GV_RESV_QTY);
               WB.WOB_FINAL_QTY := WB.WOB_FINAL_QTY - GV_RESV_QTY;
           MY_ORD_QTY := WB.WOB_FINAL_QTY;
           MY_DOCK_DEL_DATE := NULL;

           IF wb.pick_date is not null THEN   --12869soln
              MY_DUE_DATE := BOM_DUE_DATE(wb.pick_DATE,WB.BOM_LTO);
           ELSE
              MY_DUE_DATE := BOM_DUE_DATE(PWO.START_DATE,WB.BOM_LTO);
       END IF ;

           MY_SOURCE := 'WOB';
           IF MY_MODULE != 'MRP' OR WB.MASTSCHED != 'Y' THEN
               MY_REFERENCE := PWO.WO_NUM;
               MY_REF_LINE := PWO.WO_LINE;
               MY_MOVE_FLAG := ' ';
               MY_ASSEM := ASSEM_ITEM;
               MY_ASSEM_REVISION := ASSEM_REV;
               MY_LLC := LPAD(TO_CHAR(WB.LLC),3,'0');
                IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
               ELSE
                    MY_PQX := 'N';
                END IF;
               NEXT_DET_SEQ ;
               MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
               IF MY_MODULE = 'MPS' AND WB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                   MY_MPS_TYPE := 'CPO';
               END IF;
               MY_SCHED_CODE := ' ';
               MY_RTNG_USED  := ' ';
               MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;
                 g_extra_pegged_demand_qty := 0;
                   Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'WOB',MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_CCN,MY_MAS_LOC,
                        PWO.WO_NUM,PWO.WO_LINE,WB.WO_BOM_USEQ,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                        MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,MY_PROC_SEQ,g_cpo_for_incr,g_extra_pegged_demand_qty);
                    IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN
                     MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
                   END IF;

                   IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,WB.ITEM,WB.REVISION,MY_ORD_QTY ,MY_DUE_DATE);
                   END IF;
                   MRGENU_ADD_NET_DET;
                   IF NVL(g_extra_pegged_demand_qty,0)  > 0  AND NVL(g_cpo_for_incr,' ') = 'Y' THEN
                         MY_PQX := 'Q' ;
                         NEXT_DET_SEQ ;
                         MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
             MY_ORD_QTY := g_extra_pegged_demand_qty;
             IF MY_MPS_TYPE != 'CPO' THEN
                         MRGENU_ADD_HDR_COMP(MY_LLC,WB.ITEM,WB.REVISION,MY_ORD_QTY,MY_DUE_DATE);
                         END IF;
             MRGENU_ADD_NET_DET;
               END IF;

           END IF;
/* ********* RESTORE PARENT INFORMATION ********* */
            MY_ITEM            := ASSEM_ITEM;
            MY_REVISION        := ASSEM_REV;
            MY_LLC             := ASSEM_LLC;
            MY_NET_SEQ         := ASSEM_NET_SEQ;
            MY_PQX             := ASSEM_PQX;
            MY_MPS_TYPE        := ASSEM_TYPE;
            g_mas_loc_type     := assem_mas_loc_type;
        END LOOP;
    ELSE   --PRD 1026
           FOR WB IN WOORGBOM_CUR(PWO.WO_NUM,PWO.WO_LINE)
           LOOP
            IF WB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
            MRGENU_MRPEXC(PWO.WO_NUM) ;
           END IF;
           MY_ITEM := WB.ITEM;
           MY_REVISION := WB.REVISION;
           g_mas_loc_type := get_mas_loc_type;
            BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM itccnadd
               WHERE ccn = my_ccn AND item = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
           END;
           U_Rescom('WOB',MY_CCN,MY_MAS_LOC,PWO.WO_NUM,PWO.WO_LINE,WB.WOORGBOM_USEQ,GV_RESV_FLAG,GV_RESV_QTY);
           WB.WOB_FINAL_QTY := WB.WOB_FINAL_QTY - GV_RESV_QTY;
           MY_ORD_QTY := WB.WOB_FINAL_QTY;
           MY_DOCK_DEL_DATE := NULL;
           g_sub_bom_useq := wb.woorgbom_useq; --PRD 1026-2
           -- ms

Msg('101 pwo start date:'||pwo.start_date,101);
           --MY_DUE_DATE := BOM_DUE_DATE(MY_START_DATE,WB.BOM_LTO);
           MY_DUE_DATE := BOM_DUE_DATE(PWO.START_DATE,WB.BOM_LTO);
           MY_DUE_TIME := MY_START_TIME;
           --
           MY_SOURCE := 'WOB';
           IF MY_MODULE != 'MRP' OR WB.MASTSCHED != 'Y' THEN
               MY_REFERENCE := PWO.WO_NUM;
               MY_REF_LINE := PWO.WO_LINE;
               MY_MOVE_FLAG := ' ';
               MY_ASSEM := ASSEM_ITEM;
               MY_ASSEM_REVISION := ASSEM_REV;
               MY_LLC := LPAD(TO_CHAR(WB.LLC),3,'0');
                IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
               ELSE
                    MY_PQX := 'N';
                END IF;
               NEXT_DET_SEQ ;
               MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
               IF MY_MODULE = 'MPS' AND WB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                   MY_MPS_TYPE := 'CPO';
               END IF;
               MY_SCHED_CODE := ' ';
               MY_RTNG_USED  := ' ';
               MY_START_DATE := NULL;
               MY_WO_ORD_QTY := 0;

               g_extra_pegged_demand_qty := 0; -- PRD 1026
               Mrp_Peg_Exc.MAIN(MY_PROCESS_ID,'WOB',MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_CCN,MY_MAS_LOC,
                  PWO.WO_NUM,PWO.WO_LINE,WB.WOORGBOM_USEQ,MY_ORD_QTY,MY_DUE_DATE,MY_ITEM,
                  MY_REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,
                  MY_PROC_SEQ,g_cpo_for_incr,g_extra_pegged_demand_qty ) ; -- PRD 1026
               IF NVL(g_cpo_for_incr,' ') = 'Y' AND NVL(g_extra_pegged_demand_qty,0) > 0 THEN -- PRD 1026
                     MY_ORD_QTY := MY_ORD_QTY - g_extra_pegged_demand_qty;
               END IF;

               IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,WB.ITEM,WB.REVISION,WB.WOB_FINAL_QTY,MY_DUE_DATE);
               END IF;

Msg('110 due date:'||my_due_date,101);

                   MRGENU_ADD_NET_DET;
           END IF;
/* ********* RESTORE PARENT INFORMATION ********* */
           MY_ITEM            := ASSEM_ITEM;
           MY_REVISION        := ASSEM_REV;
           MY_LLC             := ASSEM_LLC;
           MY_NET_SEQ         := ASSEM_NET_SEQ;
           MY_PQX             := ASSEM_PQX;
           MY_MPS_TYPE        := ASSEM_TYPE;
           g_mas_loc_type     := assem_mas_loc_type;
           END LOOP;
       END IF; --- New Else clause PRD 1026
   END IF;

   g_net_det_allow_substitute := ' '; -- PRD 1026
   g_sub_bom_useq             := ' ';
   g_sub_priority_asc         := ' ';
/* ********** PROCESS ENG. BOM ****************** */
    IF PWO.BOM_USED = 'I' THEN
         FOR BO IN BOM_CUR(PWO.START_DATE) LOOP
              IF BO.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(PWO.WO_NUM) ;
               END IF;
             MY_ITEM := BO.COMP_ITEM;
             MY_REVISION := BO.COMP_REV;
             g_mas_loc_type := get_mas_loc_type;
              BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM ITCCNADD
               WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
             END;
             MY_ORD_QTY := ROUND((PWO.WO_FINAL_QTY * BO.COMP_QTY) /
                                   (1 - (BO.COMP_SHRINK_PCT / 100)),4);
             MY_DOCK_DEL_DATE := NULL;
             my_due_time := pwo.start_time; -- PRD 1026
             MY_DUE_DATE := BOM_DUE_DATE(PWO.START_DATE,BO.LTO);
             MY_SOURCE := 'WO';
              IF MY_MODULE != 'MRP' OR BO.MASTSCHED != 'Y' THEN
                 MY_REFERENCE := PWO.WO_NUM;
                 MY_REF_LINE := PWO.WO_LINE;
                 MY_MOVE_FLAG := ' ';
                  MY_ASSEM := ASSEM_ITEM;
                 MY_ASSEM_REVISION := ASSEM_REV;
                 MY_LLC := LPAD(TO_CHAR(BO.LLC),3,'0');
                  IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
                 ELSE
                    MY_PQX := 'N';
                  END IF;
                 NEXT_DET_SEQ ;
                 MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                 IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                   MY_MPS_TYPE := 'CPO';
                 END IF;
                 MY_SCHED_CODE := ' ';
                 MY_RTNG_USED  := ' ';
                 MY_START_DATE := NULL;
                  MY_WO_ORD_QTY := 0;
                 MRGENU_ADD_NET_DET;
                 IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,BO.COMP_ITEM,BO.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                  END IF;
             END IF;
/* ********* RESTORE PARENT INFORMATION ********* */
             MY_ITEM            := ASSEM_ITEM;
             MY_REVISION        := ASSEM_REV;
             MY_LLC             := ASSEM_LLC;
             MY_NET_SEQ         := ASSEM_NET_SEQ;
             MY_PQX             := ASSEM_PQX;
             MY_MPS_TYPE        := ASSEM_TYPE;
             g_mas_loc_type     := assem_mas_loc_type;
             g_by_entity := assem_planning_by_entity ;
          END LOOP;
    END IF;
END LOOP;
/* ********* RESTORE PARENT INFORMATION ********* */
MY_ITEM := ASSEM_ITEM ;
MY_REVISION := ASSEM_REV;
MY_LLC  := ASSEM_LLC;
MY_NET_SEQ := ASSEM_NET_SEQ;
MY_PQX     := ASSEM_PQX;
MY_MPS_TYPE := ASSEM_TYPE;
-- MRD 772

g_mas_loc_type     := assem_mas_loc_type;
g_by_entity        := assem_planning_by_entity;

g_aps_dates_sync := g_4_null;
g_location := g_4_null;
g_wc := g_4_null;

g_net_det_allow_substitute := ' ';  --PRD 1026
g_sub_bom_useq             := ' ';
g_sub_priority_asc         := ' ';
END MRGENU_WO;




/*
**************************************************
   CALCULATE DUE DATE FOR COMPONENT BASED ON
   START DATE OF PARENT AND LEAD TIMES
**************************************************
*/
FUNCTION BOM_DUE_DATE(CALSTDATE DATE,LTODAYS NUMBER) RETURN DATE IS
  TEMP_DATE                     DATE;
  v_cal_wc                      cal_wrkd.wrkd_wc%TYPE := ' ';
BEGIN

  --TEMP_DATE := Cal_Date(MY_CCN,CALSTDATE,NVL(LTODAYS,0),MY_WRKD_TYPE);


  IF TRIM(g_cal_budget_group) IS NULL THEN
    TEMP_DATE := Cal_Date(MY_CCN,CALSTDATE,NVL(LTODAYS,0),MY_WRKD_TYPE);
  ELSE
    -- 前回の予算単位と同じ場合は、退避してある、ＷＣを取得する。
    IF g_save_cal_budget_group = g_cal_budget_group THEN
      v_cal_wc := g_save_cal_wc;
    ELSE
      -- 予算単位毎のカレンダーＷＣ取得
      BEGIN
        SELECT cyc_user_alpha3
        INTO v_cal_wc
        FROM mrp_cyc
        WHERE cyc_user_alpha1 = g_cal_budget_group;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          v_cal_wc := ' ';
        WHEN TOO_MANY_ROWS THEN
          v_cal_wc := ' ';
      END;
      g_save_cal_budget_group := g_cal_budget_group;
      g_save_cal_wc := v_cal_wc;
    END IF;
    TEMP_DATE := Cal_Date(MY_CCN,CALSTDATE,NVL(LTODAYS,0),MY_WRKD_TYPE, v_cal_wc);
  END IF;

  RETURN (TEMP_DATE);
END BOM_DUE_DATE;

/*
*********************************************************
   ADD MSTR EXCEPTION FOR PARENT IF MPS ITEM
   UMNDET A MRP ITEM
**********************************************************
*/
--JSC last_exc_seq sequence used
PROCEDURE MRGENU_MRPEXC(L_REF VARCHAR2) IS
BEGIN
MY_LAST_EXC_SEQ := MY_LAST_EXC_SEQ + 1;
INSERT INTO MRP_EXC
      (CCN,MPS_TYPE,MRP_CYCLE_ID,ITEM,REVISION,MRP_EXC_DATE,MRP_EXC_SEQ,TYPE_,PR_RS_DATE,
       ORD_QTY,ORDER_NUM,MRP_LLC)
VALUES
      (MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_ITEM,MY_REVISION,MY_AS_OF,LPAD(TO_CHAR(EXC_SEQ.NEXTVAL),6),
       'MSTR',NULL,0,L_REF,MY_LLC);
END MRGENU_MRPEXC;

/*
******************************************************
      UPDATE/INSERT NET_HDR FOR COMPONENT
******************************************************
*/
/* MRD 835 Notes
We have two options here
1) Make no changes to this procedure but make sure that updates in mrgenu_item update all planning attributes
2) Implement the complete logic about planning_attributes in this procedure also.
Option 1 is used as it is simple
*/

PROCEDURE MRGENU_ADD_HDR_COMP(KEY_HDR VARCHAR2,KEY_ITEM VARCHAR2,
                             KEY_REV VARCHAR2,
                             ORDQTY NUMBER,DUEDATE DATE)  IS

ITM                  ITEM_CCN%ROWTYPE;
ON_ORD_QTY           NET_HDR.MRP_REM_ON_ORD_QTY%TYPE;
REQ_QTY              NET_HDR.MRP_REM_REQ_QTY%TYPE;
v_by_entity          VARCHAR2(1);
v_issue_qty_multiple ITCCNADD.issue_qty_multiple%TYPE;
v_entity_max_stock   ITCCNADD.entity_max_stock%TYPE;
--v_ord_qty NUMBER; -- PRD 1026 touched on the basis of other version code
--v_req_qty NUMBER;

-- PRD 1026-2
v_sub_dem_qty        net_hdr.mrp_rem_req_qty%TYPE := 0 ;
v_sub_sup_qty        net_hdr.mrp_rem_req_qty%TYPE := 0 ;
BEGIN
SELECT * INTO ITM
FROM ITEM_CCN
WHERE
  (CCN = MY_CCN) AND
  (ITEM = KEY_ITEM) AND
   (REVISION = KEY_REV);
SELECT NVL(planning_by_entity,g_4_null),NVL(issue_qty_multiple,0),NVL(entity_max_stock,0)
INTO v_by_entity,v_issue_qty_multiple,v_entity_max_stock
FROM ITCCNADD
WHERE (CCN = MY_CCN) AND  (ITEM = KEY_ITEM) AND   (REVISION = KEY_REV);

ON_ORD_QTY := 0;
REQ_QTY    := 0;
IF ORDQTY < 0 THEN
  ON_ORD_QTY := (0 - ORDQTY);
ELSE
 IF MY_FOR_DEM = 'Y' AND DUEDATE >= MY_DEM_FENCE THEN
      REQ_QTY := ORDQTY;
  END IF;
END IF;
IF NVL(GV_PEGGED_FLAG,'N') = 'Y' THEN
        ON_ORD_QTY := 0;
        REQ_QTY    := 0;
END IF;
--JSC reverse update / insertion
BEGIN
 INSERT INTO NET_HDR
      (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,ITEM,REVISION,ABC,MRP_LLC,ANALYST,
       MRP_REM_ON_ORD_QTY,MRP_REM_REQ_QTY,ORD_QTY,ORD_QTY_MULT,ORDPOINT,
       MINSTOCK,MAXSTOCK,SAFE_QTY,STOCK_UM,AUTOREQ,AUTOWO,EXPENSED,FINGOOD,
       PHANTOM,MAKE,MASTSCHED,SPARE,PLANNED,DTS_LT,FIX_LT,PREP_LT,PULL_LT,
       REQ_LT,SAFE_LT,VAR_LT,REVIEWCYC,SCRAP_PCT,DEMFENCE,PLANFENCE,ORDPOLICY,
       DELPOLICY,AUTO_REP,STOCK,CONTRACT,CPO_AUTO_CONV_TYPE,COST_METHOD,
       MRP_JITM_PROC_SEQ,MAT_SUPPLY,planning_by_entity,issue_qty_multiple,entity_max_stock
       ,dts_lt_in_hrs, fix_lt_in_hrs, prep_lt_in_hrs, pull_lt_in_hrs -- PRD 1026
       , req_lt_in_hrs,safe_lt_in_hrs, var_lt_in_hrs
       ,mrp_sub_demand_qty,mrp_sub_last_cpo_date, mrp_sub_last_cpo_time,mrp_sub_mov_sup_qty
       ,mrp_sub_non_mov_sup_qty, mrp_sub_renetting ) -- PRD 1026 end
    VALUES
       (MY_CCN,MY_MPS_TYPE,MY_CYCLE,KEY_HDR,KEY_ITEM,KEY_REV,ITM.ABC,LPAD(TO_CHAR(ITM.LLC),3,0),ITM.ANALYST,ON_ORD_QTY,
        REQ_QTY,ITM.ORD_QTY,ITM.ORD_QTY_MULT,ITM.ORDPOINT,ITM.MINSTOCK,ITM.MAXSTOCK,ITM.SAFE_QTY,
        ITM.STOCK_UM,ITM.AUTOREQ,ITM.AUTOWO,ITM.EXPENSED,ITM.FINGOOD,ITM.PHANTOM,ITM.MAKE,
        ITM.MASTSCHED,ITM.SPARE,ITM.PLANNED,ITM.DTS_LT,ITM.FIX_LT,ITM.PREP_LT,ITM.PULL_LT,ITM.REQ_LT,
        ITM.SAFE_LT,ITM.VAR_LT,ITM.REVIEWCYC,ITM.SCRAP_PCT,ITM.DEMFENCE,ITM.PLANFENCE,ITM.ORDPOLICY,
        ITM.DELPOLICY,ITM.AUTO_REP,ITM.STOCK,ITM.CONTRACT,ITM.CPO_AUTO_CONV_TYPE,ITM.COST_METHOD,
        MY_NET_PROC_NO,ITM.MAT_SUPPLY,v_by_entity,v_issue_qty_multiple, v_entity_max_stock
        ,itm.dts_lt_in_hrs, itm.fix_lt_in_hrs, itm.prep_lt_in_hrs,'N' -- PRD 1026
        , itm.req_lt_in_hrs , itm.safe_lt_in_hrs, itm.var_lt_in_hrs
        , v_sub_dem_qty, g_low_date ,g_low_time, v_sub_sup_qty ,0 ,' '); -- PRD 1026
  --MRD 772

--JSC get next my_net_proc_no
MY_NET_PROC_NO := MOD(MY_NET_PROC_NO, MY_TOT_PROC) + 1 ;
EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN

/* ******* UPDATE NET_HDR ********** */
--JSC same logic for updating qty(s) which started with 0 instead of row values.
UPDATE NET_HDR SET
---MRD835   ABC = ITM.ABC ,
---MRD835   ANALYST = ITM.ANALYST ,
   MRP_REM_ON_ORD_QTY = MRP_REM_ON_ORD_QTY + ON_ORD_QTY,
   MRP_REM_REQ_QTY    = MRP_REM_REQ_QTY + REQ_QTY,
---MRD835 ORD_QTY = ITM.ORD_QTY,
---MRD835   ORD_QTY_MULT = ITM.ORD_QTY_MULT,
---MRD835   ORDPOINT = ITM.ORDPOINT,
   MRP_LLC = LPAD(TO_CHAR(ITM.LLC),3,0),
---MRD835   MINSTOCK = ITM.MINSTOCK,
---MRD835   MAXSTOCK = ITM.MAXSTOCK,
---MRD835   SAFE_QTY = ITM.SAFE_QTY,
   STOCK_UM = ITM.STOCK_UM,
   AUTOREQ = ITM.AUTOREQ,
   AUTOWO = ITM.AUTOWO,
   EXPENSED = ITM.EXPENSED,
---MRD835   FINGOOD = ITM.FINGOOD,
---MRD835   PHANTOM = ITM.PHANTOM,
---MRD835   MAKE = ITM.MAKE,
   MASTSCHED = ITM.MASTSCHED,
   SPARE = ITM.SPARE,
   PLANNED = ITM.PLANNED,
---MRD835   DTS_LT = ITM.DTS_LT,
---MRD835   FIX_LT = ITM.FIX_LT,
---MRD835   PREP_LT = ITM.PREP_LT,
---MRD835   PULL_LT = ITM.PULL_LT,
---MRD835   REQ_LT = ITM.REQ_LT,
---MRD835   SAFE_LT = ITM.SAFE_LT,
---MRD835   VAR_LT = ITM.VAR_LT,
   REVIEWCYC = ITM.REVIEWCYC,
---MRD835   SCRAP_PCT = ITM.SCRAP_PCT,
---MRD835   DEMFENCE = ITM.DEMFENCE,
---MRD835   PLANFENCE = ITM.PLANFENCE,
---MRD835   ORDPOLICY = ITM.ORDPOLICY,
---MRD835   DELPOLICY = ITM.DELPOLICY,
   AUTO_REP = ITM.AUTO_REP,
   STOCK = ITM.STOCK,
   CONTRACT = ITM.CONTRACT,-- MRD 835 still used from item_ccn
   CPO_AUTO_CONV_TYPE = ITM.CPO_AUTO_CONV_TYPE,
   COST_METHOD = ITM.COST_METHOD
WHERE
   (CCN = MY_CCN) AND
   (MPS_TYPE = MY_MPS_TYPE) AND
   (MRP_CYCLE_ID = MY_CYCLE) AND
   (MRP_LLC_HDR = KEY_HDR) AND
   (ITEM = KEY_ITEM) AND
   (REVISION = KEY_REV);
END;
--MRD 772
--IF v_by_entity = 'Y' THEN
  if ( v_by_entity = 'Y' or g_ml_planning_attributes = 'Y') then -- PRD 32517

   BEGIN
   INSERT INTO MRENTHDR
         (CCN, mps_type, mrp_cycle_id, mrp_llc_hdr, ITEM, revision, MAS_LOC,  mrp_rem_on_ord_qty, mrp_rem_req_qty
         , mrp_sub_demand_qty,mrp_sub_last_cpo_date,mrp_sub_last_cpo_time,mrp_sub_mov_sup_qty --PRD 1026
         , mrp_sub_non_mov_sup_qty,mrp_sub_renetting )
      VALUES(my_ccn,my_mps_type,my_cycle,'999',key_item,key_rev,my_mas_loc,on_ord_qty,req_qty
         ,v_sub_dem_qty, g_low_date,g_low_time, v_sub_sup_qty, 0, ' ' ); -- PRD 1026
   EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN
         UPDATE MRENTHDR SET
         mrp_rem_on_ord_qty = mrp_rem_on_ord_qty + on_ord_qty,
         mrp_rem_req_qty    = mrp_rem_req_qty    + req_qty
      WHERE
         (CCN = MY_CCN) AND   (MPS_TYPE = MY_MPS_TYPE) AND   (MRP_CYCLE_ID = MY_CYCLE)
         AND  (MRP_LLC_HDR = KEY_HDR) AND   (ITEM = KEY_ITEM) AND   (REVISION = KEY_REV)
      AND MAS_LOC = my_mas_loc ;
      -- returning mrp_rem_on_ord_qty,mrp_rem_req_qty INTO v_ord_qty,v_req_qty; PRD 1026 Redundant as not used
   END;
END IF;

COMMIT;
END MRGENU_ADD_HDR_COMP;

/*
*******************************************
          PROCESS FIRM PLANNED ORDERS
********************************************
*/
-- MRD 772
PROCEDURE MRGENU_FPO IS
ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
ASSEM_REV       ITEM_CCN.REVISION%TYPE;
ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
ASSEM_PQX       NET_DET.PQX%TYPE;
ASSEM_TYPE     NET_DET.MPS_TYPE%TYPE;
assem_mas_loc_type VARCHAR2(1);
assem_planning_by_entity VARCHAR2(1); --PRD 32517 should be ok for mrgenu_fpo
v_date_set     VARCHAR2(1); -- PRD 1026


CURSOR PFPOMRP_CUR(p_date_set VARCHAR2 default ' ') IS
SELECT  PFPO.FPO_NUM,PFPO.FPO_LINE,
    NVL(DECODE(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,-- PRD 1026
      '3',a.firm_inv_start_date,'4',a.prom_inv_start_date,
          a.reqd_inv_start_date),a.reqd_inv_start_date) wo_start_date,
    NVL(trim(DECODE(p_date_set, '1', a.reqd_inv_start_time,'2',a.plan_inv_start_time,
      '3',a.firm_inv_start_time,'4',a.prom_inv_start_time,
          a.reqd_inv_start_time)),a.reqd_inv_start_time) wo_start_time,
    NVL(DECODE(p_date_set, '1', fpo.wo_due_date,'2',a.plan_due_date,
      '3',a.firm_due_date, '4',a.prom_due_date,
          fpo.wo_due_date),fpo.wo_due_date) wo_due_date,
    NVL(trim(DECODE(p_date_set, '1', fpo.wo_due_time,'2',a.plan_due_time,
      '3',a.firm_due_time,'4',a.prom_due_time,
          fpo.wo_due_time)),fpo.wo_due_time) wo_due_time,
    (FPO.ORD_QTY - FPO.CONVERTED_QTY) FPO_FINAL_QTY, FPO.ORD_QTY,
    FPO.WO_RTNG_USED,FPO.WO_BOM_USED,FPO.WO_SCHED_CODE, FPO.WO_MOVABLE,
    DECODE(NVL(fpo.comp_sub_method,' '),' ',' ','Y') allow_substitute --PRD 1026
FROM P_FPOMRP PFPO,FPO, FPOADD A -- PRD 1026
WHERE
        (PFPO.CCN = MY_CCN)                     AND
        (PFPO.MAS_LOC = MY_MAS_LOC)             AND
        (PFPO.ITEM = MY_ITEM)                   AND
        (PFPO.REVISION = MY_REVISION)           AND
        (FPO.CCN = PFPO.CCN)                    AND
        (FPO.MAS_LOC = PFPO.MAS_LOC)            AND
        (FPO.FPO_NUM = PFPO.FPO_NUM)            AND
        (FPO.FPO_LINE = PFPO.FPO_LINE)          AND
        (FPO.WO_NETTABLE = 'Y')                 AND
        ((FPO.ORD_QTY - FPO.CONVERTED_QTY) > 0) AND
        ((NVL(DECODE(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,'3',a.firm_inv_start_date,
              '4',a.prom_inv_start_date,a.reqd_inv_start_date),a.reqd_inv_start_date) IS NULL)
          OR (NVL(DECODE(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,'3',a.firm_inv_start_date,
              '4',a.prom_inv_start_date,a.reqd_inv_start_date),a.reqd_inv_start_date) <= MY_PLAN_THRU_DATE)) AND
        (a.ccn      = fpo.ccn)                  AND
        (a.mas_loc  = fpo.mas_loc)              AND
        (a.fpo_num  = fpo.fpo_num)              AND
        (a.fpo_line = fpo.fpo_line)
ORDER BY FPO.FPO_NUM,FPO.FPO_LINE ;

/*
**************************
  FPO BOM CURSOR
**************************
*/
CURSOR FPOBOM_CUR(FBFPO_NUM VARCHAR2,FBFPO_LINE VARCHAR2) IS
       SELECT   FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.BOM_COMP_QTY,
               FPOB.BOM_COMP_SHRINK_PCT,FPOB.BOM_LTO,ITM.MASTSCHED,
                ITM.LLC,ITM.PLANNED, FPOB.PICK_DATE  --12869soln
                ,FPOB.FIRM_PICK_date,FPOB.FIRM_PICK_TIME, fpob.fpo_bom_useq --PRD 1026
       FROM FPO_BOM FPOB,ITEM_CCN ITM
       WHERE
        (FPOB.CCN = MY_CCN)                AND
        (FPOB.MAS_LOC = MY_MAS_LOC)        AND
        (FPOB.FPO_NUM = FBFPO_NUM)           AND
        (FPOB.FPO_LINE = FBFPO_LINE)         AND
        (FPOB.BOM_COMP_QTY <> 0)               AND
        (FPOB.ALT_COMP = ' ')              AND
        (ITM.CCN = FPOB.CCN)               AND
        (ITM.ITEM = FPOB.BOM_COMP_ITEM)             AND
       (ITM.REVISION = FPOB.BOM_COMP_REV)     AND
        (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.FPO_BOM_USEQ ;
-- PRD 1026
 CURSOR FPORGBOM_CUR(FBFPO_NUM VARCHAR2,FBFPO_LINE VARCHAR2) IS
       SELECT   FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.BOM_COMP_QTY,
               FPOB.BOM_COMP_SHRINK_PCT,FPOB.BOM_LTO,ITM.MASTSCHED,ITM.LLC,ITM.PLANNED,
               fpob.fporgbom_useq  --PRD 1026-2
       FROM FPORGBOM FPOB,ITEM_CCN ITM
       WHERE
        (FPOB.CCN = MY_CCN)                   AND
        (FPOB.MAS_LOC = MY_MAS_LOC)           AND
        (FPOB.FPO_NUM = FBFPO_NUM)            AND
        (FPOB.FPO_LINE = FBFPO_LINE)          AND
        (FPOB.BOM_COMP_QTY <> 0)              AND
        (FPOB.ALT_COMP = ' ')                 AND
        (ITM.CCN = FPOB.CCN)                  AND
        (ITM.ITEM = FPOB.BOM_COMP_ITEM)       AND
       (ITM.REVISION = FPOB.BOM_COMP_REV)     AND
        (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.FPORGBOM_USEQ ;


/*
****************************
   EG BOM CURSOR
****************************
*/
CURSOR BOM_CUR(STDATE DATE) IS
         SELECT  BOM.COMP_ITEM,BOM.COMP_REV,BOM.COMP_QTY,BOM.COMP_SHRINK_PCT,BOM.LTO,
                  ITM.MASTSCHED,ITM.LLC,ITM.PLANNED
         FROM BOM,ITEM_CCN ITM
         WHERE
         (BOM.CCN = MY_CCN)              AND
         (BOM.BCR_TYPE = 'CUR')           AND
          (BOM.ITEM = MY_ITEM)            AND
         (BOM.REVISION = MY_REVISION)    AND
         (BOM.BCR_ALT = ' ')             AND
         (ITM.CCN = BOM.CCN)             AND
         (ITM.ITEM = BOM.COMP_ITEM)      AND
         (ITM.REVISION = BOM.COMP_REV)   AND
         ((BOM.EFFBEG IS NULL) OR (STDATE >= BOM.EFFBEG))          AND
         (BOM.COMP_QTY != 0)              AND
          (BOM.ALT_COMP = ' ')            AND
         (BOM.EFFEND IS NULL OR STDATE <= BOM.EFFEND) AND
          (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
          (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY BOM.COMP_ITEM,BOM.COMP_REV,BOM.BOM_USEQ ;
BEGIN
/* ******* SAVE PARENT INFORMATION ********* */
ASSEM_ITEM := MY_ITEM;
ASSEM_REV  := MY_REVISION;
ASSEM_LLC  := MY_LLC;
ASSEM_NET_SEQ := MY_NET_SEQ;
ASSEM_PQX     := MY_PQX;
ASSEM_TYPE    := MY_MPS_TYPE;
assem_mas_loc_type := g_mas_loc_type;
assem_planning_by_entity := g_by_entity;
BEGIN -- PRD 1026
  SELECT DECODE(NVL(material_date_set, '1'),' ',1,material_date_set) INTO v_date_set
  FROM pln_type b
  WHERE  b.ccn = my_ccn AND b.mas_loc = my_mas_loc AND b.pln_type_ord_type = 'FPO' ;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    v_date_set := 1;
END;

FOR PFPO IN PFPOMRP_CUR(v_date_set) LOOP
    MY_ITEM            := ASSEM_ITEM;
    MY_REVISION        := ASSEM_REV;
    MY_LLC             := ASSEM_LLC;
    MY_NET_SEQ         := ASSEM_NET_SEQ;
    MY_PQX             := ASSEM_PQX;
    MY_MPS_TYPE        := ASSEM_TYPE;
    MY_ORD_QTY         := PFPO.FPO_FINAL_QTY;
    MY_DOCK_DEL_DATE   := PFPO.WO_DUE_DATE;
    MY_DUE_DATE        := MRGENU_DUE_DATE;
    MY_SOURCE          := 'FPO';
    MY_REFERENCE       := PFPO.FPO_NUM;
    MY_REF_LINE        := PFPO.FPO_LINE;
    MY_MOVE_FLAG       := PFPO.WO_MOVABLE;
    MY_SCHED_CODE      := PFPO.WO_SCHED_CODE;
    MY_RTNG_USED       := PFPO.WO_RTNG_USED;
    MY_START_DATE      := PFPO.WO_START_DATE;
    g_by_entity := assem_planning_by_entity ;
    MRGENU_MRGENREP;
    MY_WO_ORD_QTY     := 0;
    MY_ASSEM          := ' ';
    MY_ASSEM_REVISION := ' ';
    assem_mas_loc_type := g_mas_loc_type;

    MRGENU_ADD_NET_DET;

-- jni 03/12/2001 - mrd 257

   IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
      mrgenu_past_exc;
   END IF;
-- PRD 1026-2
    IF g_cyc_substitute = 'Y' AND pfpo.allow_substitute = 'Y' AND my_move_flag = 'Y' THEN
      g_net_det_allow_substitute := pfpo.allow_substitute ;
      BEGIN
        SELECT NVL(subpr_asc,' '), g_sub_exc_grp  INTO g_sub_priority_asc, g_sub_exc_grp
        FROM fpo_bhdr hdr
        WHERE (my_ccn = hdr.ccn) AND (my_mas_loc = hdr.mas_loc) AND
          (pfpo.fpo_num = hdr.fpo_num) AND (pfpo.fpo_line = hdr.fpo_line);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          g_sub_priority_asc         := 'Y';
          g_sub_exc_grp              := ' ';
      END;
    ELSE
      g_net_det_allow_substitute := ' ';
      g_sub_bom_useq             := ' ';
      g_sub_priority_asc         := ' ';
      g_sub_exc_grp              := ' ';
    END IF;

/*  ********** PROCESS FPO BOM *********** */
    IF PFPO.WO_BOM_USED = 'F' THEN
      IF MY_MOVE_FLAG = ' '  OR g_mfg_iom_flag = ' ' THEN -- PRD 1026
        FOR FPB IN FPOBOM_CUR(PFPO.FPO_NUM,PFPO.FPO_LINE) LOOP
            IF FPB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
               MRGENU_MRPEXC(PFPO.FPO_NUM) ;
           END IF;
           MY_ITEM := FPB.BOM_COMP_ITEM;
           MY_REVISION := FPB.BOM_COMP_REV;
            BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM ITCCNADD
               WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
           END;
           g_mas_loc_type := get_mas_loc_type;
           MY_ORD_QTY := ROUND((PFPO.FPO_FINAL_QTY * FPB.BOM_COMP_QTY) /
                                    (1 - (FPB.BOM_COMP_SHRINK_PCT / 100)),4);
           MY_DOCK_DEL_DATE := NULL;
           g_sub_bom_useq := fpb.fpo_bom_useq ;--PRD 1026-2

          /* IF fpb.pick_date IS NULL THEN  --12869soln
              MY_DUE_DATE := BOM_DUE_DATE(PFPO.WO_START_DATE,FPB.BOM_LTO);
           ELSE
              MY_DUE_DATE := BOM_DUE_DATE(fpb.pick_DATE,FPB.BOM_LTO);
          END IF ;*/ -- PRD 1026
          IF fpb.FIRM_PICK_DATE IS NULL THEN -- PRD 1026 confirm if OK
              my_due_date := pfpo.wo_start_date;
              my_due_time := pfpo.wo_start_time;
           ELSE
              my_due_date := fpb.firm_pick_date;
              my_due_time := fpb.firm_pick_time;
           END IF;
           MY_DUE_DATE := BOM_DUE_DATE(my_due_date,fpb.BOM_LTO); -- PRD 1026

           MY_SOURCE := 'FPB';
           IF MY_MODULE != 'MRP' OR FPB.MASTSCHED != 'Y' THEN
                MY_REFERENCE := PFPO.FPO_NUM;
               MY_REF_LINE := PFPO.FPO_LINE;
               MY_MOVE_FLAG := ' ';
                MY_ASSEM := ASSEM_ITEM;
               MY_ASSEM_REVISION := ASSEM_REV;
               MY_LLC := LPAD(TO_CHAR(FPB.LLC),3,'0');
               IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
               ELSE
                    MY_PQX := 'N';
                END IF;
                NEXT_DET_SEQ ;
               MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
               IF MY_MODULE = 'MPS' AND FPB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                    MY_MPS_TYPE := 'CPO';
               END IF;
               MY_SCHED_CODE := ' ';
               MY_RTNG_USED  := ' ';
               MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;
               MRGENU_ADD_NET_DET;
               IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,FPB.BOM_COMP_ITEM,FPB.BOM_COMP_REV,
                                        MY_ORD_QTY,MY_DUE_DATE);
                END IF;
           END IF;
/* ******** RESTORE PARENT INFORMATION *********** */
            MY_ITEM            := ASSEM_ITEM;
            MY_REVISION        := ASSEM_REV;
            MY_LLC             := ASSEM_LLC;
            MY_NET_SEQ         := ASSEM_NET_SEQ;
            MY_PQX             := ASSEM_PQX;
            MY_MPS_TYPE        := ASSEM_TYPE;
            g_mas_loc_type     := assem_mas_loc_type ;


        END LOOP;
   else -- PRD 1026 New Clause
      FOR FPB IN FPORGBOM_CUR(PFPO.FPO_NUM,PFPO.FPO_LINE)
      LOOP
            IF FPB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
               MRGENU_MRPEXC(PFPO.FPO_NUM) ;
           END IF;
           MY_ITEM := FPB.BOM_COMP_ITEM;
           MY_REVISION := FPB.BOM_COMP_REV;
            BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM itccnadd
               WHERE ccn = my_ccn AND item = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
           END;
           g_mas_loc_type := get_mas_loc_type;
           MY_ORD_QTY := ROUND((PFPO.FPO_FINAL_QTY * FPB.BOM_COMP_QTY) /
                                    (1 - (FPB.BOM_COMP_SHRINK_PCT / 100)),4);
           MY_DOCK_DEL_DATE := NULL;
           g_sub_bom_useq := fpb.fporgbom_useq ; --PRD 1026-2
           -- Change here by ms
           --MY_DUE_DATE  := BOM_DUE_DATE(MY_START_DATE,FPB.BOM_LTO);
           my_due_time  := MY_START_TIME;
           MY_DUE_DATE := BOM_DUE_DATE(PFPO.WO_START_DATE,FPB.BOM_LTO);
           --
           MY_SOURCE := 'FPB';
           IF MY_MODULE != 'MRP' OR FPB.MASTSCHED != 'Y' THEN
                MY_REFERENCE := PFPO.FPO_NUM;
               MY_REF_LINE := PFPO.FPO_LINE;
               MY_MOVE_FLAG := ' ';
                MY_ASSEM := ASSEM_ITEM;
               MY_ASSEM_REVISION := ASSEM_REV;
               MY_LLC := LPAD(TO_CHAR(FPB.LLC),3,'0');
               IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
               ELSE
                    MY_PQX := 'N';
                END IF;
                NEXT_DET_SEQ ;
               MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
               IF MY_MODULE = 'MPS' AND FPB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                    MY_MPS_TYPE := 'CPO';
               END IF;
               MY_SCHED_CODE := ' ';
               MY_RTNG_USED  := ' ';
               MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;
                 Msg('203:'||my_due_date,300);
               MRGENU_ADD_NET_DET;
               IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,FPB.BOM_COMP_ITEM,FPB.BOM_COMP_REV,
                                        MY_ORD_QTY,MY_DUE_DATE);
                END IF;
           END IF;
/* ******** RESTORE PARENT INFORMATION *********** */
            MY_ITEM            := ASSEM_ITEM;
            MY_REVISION        := ASSEM_REV;
            MY_LLC             := ASSEM_LLC;
            MY_NET_SEQ         := ASSEM_NET_SEQ;
            MY_PQX             := ASSEM_PQX;
            MY_MPS_TYPE        := ASSEM_TYPE;
            g_mas_loc_type     := assem_mas_loc_type ;
        END LOOP;
      end if; -- PRD 1026
   END IF;
   g_net_det_allow_substitute := ' '; -- PRD 1026-2
   g_sub_bom_useq             := ' ';
   g_sub_priority_asc         := ' ';
/* ************** PROCESS EG BOM **************** */
    IF PFPO.WO_BOM_USED = 'I' THEN
         FOR BO IN BOM_CUR(PFPO.WO_START_DATE) LOOP
              IF BO.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(PFPO.FPO_NUM) ;
               END IF;
             MY_ITEM := BO.COMP_ITEM;
             MY_REVISION := BO.COMP_REV;
              BEGIN
               SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
               FROM ITCCNADD
               WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
             EXCEPTION
               WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
             END;
             g_mas_loc_type := get_mas_loc_type;
             MY_ORD_QTY := ROUND((PFPO.FPO_FINAL_QTY * BO.COMP_QTY) /
                                    (1 - (BO.COMP_SHRINK_PCT / 100)),4);
             MY_DOCK_DEL_DATE := NULL;
             MY_DUE_DATE := BOM_DUE_DATE(PFPO.WO_START_DATE,BO.LTO);
             MY_DUE_TIME      := PFPO.WO_START_TIME; --PRD 1026
             MY_SOURCE := 'FPO';
             IF MY_MODULE != 'MRP' OR BO.MASTSCHED != 'Y' THEN
                 MY_REFERENCE := PFPO.FPO_NUM;
                 MY_REF_LINE := PFPO.FPO_LINE;
                 MY_MOVE_FLAG := ' ';
                  MY_ASSEM := ASSEM_ITEM;
                 MY_ASSEM_REVISION := ASSEM_REV;
                 MY_LLC := LPAD(TO_CHAR(BO.LLC),3,'0');
                  IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
                 ELSE
                    MY_PQX := 'N';
                  END IF;
                 NEXT_DET_SEQ ;
                 MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                 IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                   MY_MPS_TYPE := 'CPO';
                 END IF;
                 MY_SCHED_CODE := ' ';
                 MY_RTNG_USED  := ' ';
                 MY_START_DATE := NULL;
                  MY_WO_ORD_QTY := 0;
                 MRGENU_ADD_NET_DET;
                 IF MY_MPS_TYPE != 'CPO' THEN
                    MRGENU_ADD_HDR_COMP(MY_LLC,BO.COMP_ITEM,BO.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                  END IF;
             END IF;
/* ********** RESTORE PARENT INFORMATION ********** */
             MY_ITEM            := ASSEM_ITEM;
             MY_REVISION        := ASSEM_REV;
             MY_LLC             := ASSEM_LLC;
             MY_NET_SEQ         := ASSEM_NET_SEQ;
             MY_PQX             := ASSEM_PQX;
             MY_MPS_TYPE        := ASSEM_TYPE;
             g_mas_loc_type     := assem_mas_loc_type ;
             g_by_entity := assem_planning_by_entity ;

          END LOOP;
    END IF;
END LOOP;
/* ********** RESTORE PARENT INFORMATION ********** */
MY_ITEM := ASSEM_ITEM ;
MY_REVISION := ASSEM_REV;
MY_LLC  := ASSEM_LLC;
MY_NET_SEQ := ASSEM_NET_SEQ;
MY_PQX     := ASSEM_PQX;
MY_MPS_TYPE := ASSEM_TYPE;
g_mas_loc_type     := assem_mas_loc_type ;
g_by_entity       := assem_planning_by_entity ;
g_wc := g_4_null ;
g_net_det_allow_substitute := ' '; -- PRD 1026-2
g_sub_bom_useq             := ' ';
g_sub_priority_asc         := ' ';
END MRGENU_FPO;

/*
******************************************************
    PROCESS REPETITIVE SCHEDULES
******************************************************
*/
PROCEDURE MRGENU_RP IS
  /* ********** SAVE PARENT INFORMATION ************** */
  ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
  ASSEM_REV       ITEM_CCN.REVISION%TYPE;
  ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
  ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
  ASSEM_PQX       NET_DET.PQX%TYPE;
  ASSEM_TYPE      NET_DET.MPS_TYPE%TYPE;
  REM_COMPL_QTY   RP.ORD_QTY%TYPE;
  HDR_ORD_QTY     NET_DET.ORD_QTY%TYPE;
  assem_mas_loc_type VARCHAR2(1);
  assem_planning_by_entity VARCHAR2(1); --PRD 32517 should be ok for mrgenu_rp

  CURSOR RP_CUR
  IS
    SELECT RP_SCHED
          ,SCRAP_QTY
          ,COMPLETE_QTY
          ,RTNG_USED
          ,BOM_USED
          ,SCHED_CODE
          ,MOVABLE
          ,WC
          ,LOCATION
      FROM RP
     WHERE (CCN = MY_CCN)
       AND (MAS_LOC = MY_MAS_LOC)
       AND (ITEM = MY_ITEM)
       AND (REVISION = MY_REVISION)
       AND (MFG_CLOSE_DATE IS NULL)
       AND (NETTABLE = 'Y')
       AND (TYPE_ ! = 'NSD')
       AND (ORD_QTY >(COMPLETE_QTY + SCRAP_QTY))
     ORDER BY RP_SCHED;

  CURSOR RP_SCHED_CUR(SCHED VARCHAR2)
  IS
    SELECT RP_QTY
          ,RP_START_DATE
          ,RP_DATE
          ,APS_DATES_SYNC
          -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
          ,user_alpha1            rp_budget_group
          -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
      FROM RP_SCHED
     WHERE (CCN = MY_CCN)
       AND (MAS_LOC = MY_MAS_LOC)
       AND (ITEM = MY_ITEM)
       AND (REVISION = MY_REVISION)
       AND (RP_SCHED = SCHED)
       AND (RP_RC_CODE ! = 'C')
       AND (RP_START_DATE IS NULL OR RP_START_DATE <= MY_PLAN_THRU_DATE)
       -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
       AND (my_module != 'MRP' OR (my_module = 'MRP' AND user_alpha1 = g_budget_group))
       -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
     ORDER BY RP_DATE
             ,RP_RC_CODE;

  /* ****** RP BOM CURSOR ********** */
  CURSOR RPBOM_CUR(BSCHED VARCHAR2)
  IS
    SELECT RPB.COMP_ITEM
          ,RPB.COMP_REV
          ,RPB.COMP_QTY
          ,RPB.COMP_SHRINK_PCT
          ,RPB.LTO
          ,ITM.MASTSCHED
          ,ITM.LLC
          ,ITM.PLANNED
      FROM RP_BOM RPB
          ,ITEM_CCN ITM
     WHERE (RPB.CCN = MY_CCN)
       AND (RPB.MAS_LOC = MY_MAS_LOC)
       AND (RPB.RP_SCHED = BSCHED)
       AND (RPB.ITEM = MY_ITEM)
       AND (RPB.REVISION = MY_REVISION)
       AND (RPB.COMP_QTY <> 0)
       AND (RPB.ALT_COMP = ' ')
       -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
       AND (NVL(SUBSTR(rpb.user_alpha1,1,1),' ') = ' ')     -- 展開停止フラグ
       -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001
       AND (ITM.CCN = RPB.CCN)
       AND (ITM.ITEM = RPB.COMP_ITEM)
       AND (ITM.REVISION = RPB.COMP_REV)
       AND (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y')
       AND (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE ! = 'CUR'))
     ORDER BY RPB.COMP_ITEM
             ,RPB.COMP_REV
             ,RPB.RP_BOM_USEQ ;

  /* *********** EG BOM CURSOR *********** */
  CURSOR BOM_CUR(STDATE DATE)
  IS
    SELECT BOM.COMP_ITEM
          ,BOM.COMP_REV
          ,BOM.COMP_QTY
          ,BOM.COMP_SHRINK_PCT
          ,BOM.LTO
          ,ITM.MASTSCHED
          ,ITM.LLC
          ,ITM.PLANNED
      FROM BOM
          ,ITEM_CCN ITM
     WHERE (BOM.CCN = MY_CCN)
       AND (BOM.BCR_TYPE = 'CUR')
       AND (BOM.ITEM = MY_ITEM)
       AND (BOM.REVISION = MY_REVISION)
       AND (BOM.BCR_ALT = ' ')
       AND (ITM.CCN = BOM.CCN)
       AND (ITM.ITEM = BOM.COMP_ITEM)
       AND (ITM.REVISION = BOM.COMP_REV)
       AND ((BOM.EFFBEG IS NULL)
        OR (STDATE >= BOM.EFFBEG))
       AND (BOM.COMP_QTY ! = 0)
       AND (BOM.ALT_COMP = ' ')
       -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
       AND (NVL(SUBSTR(bom.user_alpha1,1,1),' ') = ' ')     -- 展開停止フラグ
       -- 2009/10/22 CR)TAKEUCHI ADD - END  V01.001
       AND (BOM.EFFEND IS NULL OR STDATE <= BOM.EFFEND)
       AND (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y')
       AND (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE ! = 'CUR'))
     ORDER BY BOM.COMP_ITEM
             ,BOM.COMP_REV
             ,BOM.BOM_USEQ ;
  BEGIN

    /* ************ SAVE PARENT INFORMATION *********** */
    ASSEM_ITEM    := MY_ITEM;
    ASSEM_REV     := MY_REVISION;
    ASSEM_LLC     := MY_LLC;
    ASSEM_NET_SEQ := MY_NET_SEQ;
    ASSEM_PQX     := MY_PQX;
    ASSEM_TYPE    := MY_MPS_TYPE;

    assem_mas_loc_type  := g_mas_loc_type  ;
    assem_planning_by_entity  := g_by_entity  ;
    FOR PRP IN RP_CUR LOOP

      REM_COMPL_QTY       := PRP.COMPLETE_QTY + PRP.SCRAP_QTY;

      FOR SRP IN RP_SCHED_CUR(PRP.RP_SCHED) LOOP
        MY_ITEM            := ASSEM_ITEM;
        MY_REVISION        := ASSEM_REV;
        MY_LLC             := ASSEM_LLC;
        MY_NET_SEQ         := ASSEM_NET_SEQ;
        MY_PQX             := ASSEM_PQX;
        MY_MPS_TYPE        := ASSEM_TYPE;
        g_mas_loc_type     := assem_mas_loc_type ;
        g_by_entity  := assem_planning_by_entity ;

        MY_ORD_QTY := 0;
        IF REM_COMPL_QTY <= 0 THEN
          MY_ORD_QTY := SRP.RP_QTY;
        ELSE
          REM_COMPL_QTY := REM_COMPL_QTY - SRP.RP_QTY;
          IF REM_COMPL_QTY < 0 THEN
            MY_ORD_QTY := (0 - REM_COMPL_QTY);
          END IF;
        END IF;

        IF MY_ORD_QTY > 0 THEN
          HDR_ORD_QTY        := MY_ORD_QTY;
          MY_DOCK_DEL_DATE   := SRP.RP_DATE;

          -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
          g_cal_budget_group := srp.rp_budget_group;
          -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

          MY_DUE_DATE        := MRGENU_DUE_DATE;

          -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
          g_cal_budget_group := ' ';
          -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

          MY_SOURCE          := 'REP';
          MY_REFERENCE       := PRP.RP_SCHED;
          MY_REF_LINE        := ' ';
          MY_MOVE_FLAG       := PRP.MOVABLE;
          MY_SCHED_CODE      := PRP.SCHED_CODE;
          MY_RTNG_USED       := PRP.RTNG_USED;
          MY_START_DATE      := NULL;
          MRGENU_MRGENREP;
          MY_WO_ORD_QTY      := 0;
          MY_ASSEM           := ' ';
          MY_ASSEM_REVISION  := ' ';
          -- MRD 772
          g_wc := g_4_null ;
          g_location := g_4_null;
          g_aps_dates_sync := srp.aps_dates_sync;
          MRGENU_ADD_NET_DET;
          g_wc := prp.WC;
          g_location := prp.location;
          g_aps_dates_sync := g_4_null;

          -- jni 02/19/2001 - mrd 257
          IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
            mrgenu_past_exc;
          END IF;
          -- end

    /* ******************* PROCESS RP BOM ******************* */
          IF PRP.BOM_USED = 'R' THEN
            FOR RPB IN RPBOM_CUR(PRP.RP_SCHED) LOOP

              IF RPB.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(PRP.RP_SCHED) ;
              END IF;

              MY_ITEM     := RPB.COMP_ITEM;
              MY_REVISION := RPB.COMP_REV;
              g_mas_loc_type := get_mas_loc_type;

              BEGIN
                SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
                 FROM ITCCNADD
                 WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
              EXCEPTION
                WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
              END;

              MY_ORD_QTY := ROUND((HDR_ORD_QTY * RPB.COMP_QTY) / (1 - (RPB.COMP_SHRINK_PCT / 100)),4);
              MY_DOCK_DEL_DATE := NULL;
              MY_DUE_DATE := BOM_DUE_DATE(SRP.RP_START_DATE,RPB.LTO);
              MY_SOURCE := 'RPB';

              IF MY_MODULE != 'MRP' OR RPB.MASTSCHED != 'Y' THEN
                MY_REFERENCE := PRP.RP_SCHED;
                MY_REF_LINE  := ' ';
                MY_MOVE_FLAG := ' ';
                MY_ASSEM     := ASSEM_ITEM;
                MY_ASSEM_REVISION := ASSEM_REV;
                MY_LLC := LPAD(TO_CHAR(RPB.LLC),3,'0');
                IF MY_ORD_QTY > 0 THEN
                  MY_PQX := 'Q' ;
                ELSE
                  MY_PQX := 'N';
                END IF;

                NEXT_DET_SEQ ;

                MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
                IF MY_MODULE = 'MPS' AND RPB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                  MY_MPS_TYPE := 'CPO';
                END IF;

                MY_SCHED_CODE := ' ';
                MY_RTNG_USED  := ' ';
                MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;

                -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
                g_netdet_budget_group := srp.rp_budget_group;
                -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

                MRGENU_ADD_NET_DET;

                -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
                g_netdet_budget_group := ' ';
                -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

                IF MY_MPS_TYPE != 'CPO' THEN
                  MRGENU_ADD_HDR_COMP(MY_LLC,RPB.COMP_ITEM,RPB.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                END IF;
              END IF;
/* ************ RESTORE PARENT INFORMATION ************ */
              MY_ITEM            := ASSEM_ITEM;
              MY_REVISION        := ASSEM_REV;
              MY_LLC             := ASSEM_LLC;
              MY_NET_SEQ         := ASSEM_NET_SEQ;
              MY_PQX             := ASSEM_PQX;
              MY_MPS_TYPE        := ASSEM_TYPE;
              g_mas_loc_type     := assem_mas_loc_type ;

            END LOOP;
          END IF;
    /* ****************** PROCESS EG BOM ******************* */
          IF PRP.BOM_USED = 'I' THEN
            FOR BO IN BOM_CUR(SRP.RP_START_DATE) LOOP

              IF BO.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
                MRGENU_MRPEXC(PRP.RP_SCHED) ;
              END IF;

              MY_ITEM     := BO.COMP_ITEM;
              MY_REVISION := BO.COMP_REV;

              BEGIN
                SELECT NVL(planning_by_entity,g_4_null) INTO g_by_entity
                FROM ITCCNADD
                WHERE CCN = my_ccn AND ITEM = my_item AND revision = my_revision ;
              EXCEPTION
                WHEN NO_DATA_FOUND THEN
                  g_by_entity := g_4_null;
              END;

              g_mas_loc_type := get_mas_loc_type;
              MY_ORD_QTY := ROUND((HDR_ORD_QTY * BO.COMP_QTY) /
                                        (1 - (BO.COMP_SHRINK_PCT / 100)),4);
              MY_DOCK_DEL_DATE := NULL;

              -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
              g_cal_budget_group := srp.rp_budget_group;
              -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

              MY_DUE_DATE := BOM_DUE_DATE(SRP.RP_START_DATE,BO.LTO);

              -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
              g_cal_budget_group := ' ';
              -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

              MY_SOURCE := 'REP';

              IF MY_MODULE != 'MRP' OR BO.MASTSCHED != 'Y' THEN
                MY_REFERENCE := PRP.RP_SCHED;
                MY_REF_LINE  := ' ';
                MY_MOVE_FLAG := ' ';
                MY_ASSEM     := ASSEM_ITEM;
                MY_ASSEM_REVISION := ASSEM_REV;
                MY_LLC := LPAD(TO_CHAR(BO.LLC),3,'0');

                IF MY_ORD_QTY > 0 THEN
                  MY_PQX := 'Q' ;
                ELSE
                  MY_PQX := 'N';
                END IF;

                NEXT_DET_SEQ ;

                MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);

                IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                  MY_MPS_TYPE := 'CPO';
                END IF;

                MY_SCHED_CODE := ' ';
                MY_RTNG_USED  := ' ';
                MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;

                -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
                g_netdet_budget_group := srp.rp_budget_group;
                -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

                MRGENU_ADD_NET_DET;

                -- 2009/10/22 CR)TAKEUCHI ADD - SATRT V01.001
                g_netdet_budget_group := ' ';
                -- 2009/10/22 CR)TAKEUCHI ADD - END   V01.001

                IF MY_MPS_TYPE != 'CPO' THEN
                  MRGENU_ADD_HDR_COMP(MY_LLC,BO.COMP_ITEM,BO.COMP_REV,MY_ORD_QTY,MY_DUE_DATE);
                END IF;

              END IF;
    /* ************ RESTORE PARENT INFORMATION ************ */
              MY_ITEM            := ASSEM_ITEM;
              MY_REVISION        := ASSEM_REV;
              MY_LLC             := ASSEM_LLC;
              MY_NET_SEQ         := ASSEM_NET_SEQ;
              MY_PQX             := ASSEM_PQX;
              MY_MPS_TYPE        := ASSEM_TYPE;
              g_mas_loc_type     := assem_mas_loc_type ;
              g_by_entity := assem_planning_by_entity ;

            END LOOP;
          END IF;
        END IF;
      END LOOP;
    END LOOP;
    /* ************ RESTORE PARENT INFORMATION ************ */
    MY_ITEM := ASSEM_ITEM ;
    MY_REVISION := ASSEM_REV;
    MY_LLC  := ASSEM_LLC;
    MY_NET_SEQ := ASSEM_NET_SEQ;
    MY_PQX     := ASSEM_PQX;
    MY_MPS_TYPE := ASSEM_TYPE;
    g_mas_loc_type     := assem_mas_loc_type ;
    g_by_entity        := assem_planning_by_entity ;

    g_wc := g_4_null ;
    g_location := g_4_null ;
    g_aps_dates_sync := g_4_null;

END MRGENU_RP;

/*
***********************************************************
       PROCESS CONFIGURED SALES ORDERS
***********************************************************
*/
PROCEDURE MRGENU_CF IS
ASSEM_ITEM      ITEM_CCN.ITEM%TYPE;
ASSEM_REV       ITEM_CCN.REVISION%TYPE;
ASSEM_LLC       NET_DET.MRP_LLC%TYPE;
ASSEM_NET_SEQ   NET_DET.MRP_NET_SEQ%TYPE;
ASSEM_PQX       NET_DET.PQX%TYPE;
ASSEM_TYPE     NET_DET.MPS_TYPE%TYPE;
REM_COMPL_QTY   RP.ORD_QTY%TYPE;
BOM_ISSUE_QTY   CSO_BOM.ISSUE_QTY%TYPE;
BOM_COMP_QTY   CSO_BOM.COMP_QTY%TYPE;
CURSOR CF_CUR IS
SELECT  PCF.SALES_CCN,PCF.SO,PCF.SO_LINE,CSO.SCRAP_QTY,CSO.COMPLETE_QTY,
        CSO.MOVABLE,CSO.ORD_QTY,CSO.GRP_REPETITIVE
FROM P_CFMRP PCF,CSO,SO
WHERE
        (PCF.CCN = MY_CCN)                  AND
       (PCF.MAS_LOC = MY_MAS_LOC)          AND
       (PCF.ITEM = MY_ITEM)                AND
       (PCF.REVISION = MY_REVISION)        AND
       (CSO.SALES_CCN = PCF.SALES_CCN)     AND
       (CSO.SO = PCF.SO)                   AND
       (CSO.SO_LINE = PCF.SO_LINE)         AND
       (SO.SALES_CCN = PCF.SALES_CCN)      AND
       (SO.SO = PCF.SO)                    AND
       (SO.SO_LINE = PCF.SO_LINE)          AND
       (NVL(SO.PRP,'N') != 'Y') AND
       (CSO.MFG_CLOSE_DATE IS NULL)        AND
       (CSO.FIN_CLOSE_DATE IS NULL)        AND
       (CSO.NETTABLE = 'Y')                AND
       (SO.REASON = ' ')
ORDER BY PCF.SO,PCF.SO_LINE;
/* ************* PRODUCTION DELIVERY CURSOR FOR ASSEMBLY ********** */
CURSOR CF_PROD_CUR(P_SALES_CCN CSO_PROD.SALES_CCN%TYPE, P_SO CSO_PROD.SO%TYPE,
                  P_SO_LINE CSO_PROD.SO_LINE%TYPE) IS
  SELECT DT_,QTY,START_DATE
 FROM CSO_PROD
 WHERE
 (SALES_CCN = P_SALES_CCN) AND
 (SO = P_SO)               AND
 (SO_LINE = P_SO_LINE)
 ORDER BY CSO_PROD_SEQ;
/* ****************** CSO BOM CURSOR ***************************** */
CURSOR CFBOM_CUR(P_SALES_CCN CSO_PROD.SALES_CCN%TYPE, P_SO CSO_PROD.SO%TYPE,
                  P_SO_LINE CSO_PROD.SO_LINE%TYPE) IS
       SELECT   CFB.OPTION_ID,CFB.OPTION_REV,CFB.COMP_QTY,
                CFB.COMP_SHRINK_PCT,CFB.LTO,CFB.ISSUE_QTY,CFB.COMMIT_QTY,
                ITM.MASTSCHED,
                ITM.LLC,ITM.PLANNED
       FROM CSO_BOM CFB,ITEM_CCN ITM
       WHERE
       (CFB.SALES_CCN = P_SALES_CCN)     AND
       (CFB.SO = P_SO)                   AND
       (CFB.SO_LINE = P_SO_LINE)         AND
       (CFB.OPTION_ID != MY_ITEM OR CFB.OPTION_REV != MY_REVISION) AND
       (CFB.COMP_QTY <> 0)               AND
       (ITM.CCN = MY_CCN)                AND
       (ITM.ITEM = CFB.OPTION_ID)        AND
       (ITM.REVISION = CFB.OPTION_REV)   AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))
         ORDER BY CFB.OPTION_ID,CFB.OPTION_REV,CFB.CSO_BOM_USEQ ;
/* ************ PRODUCTION DELIVERY CURSOR FOR COMPONENTS ************** */
CURSOR CFB_PROD_CUR(P_SALES_CCN CSO_PROD.SALES_CCN%TYPE, P_SO CSO_PROD.SO%TYPE,
                   P_SO_LINE CSO_PROD.SO_LINE%TYPE)
IS
SELECT QTY,START_DATE
FROM CSO_PROD
WHERE
  (SALES_CCN = P_SALES_CCN)  AND
  (SO = P_SO)               AND
 (SO_LINE = P_SO_LINE)
ORDER BY CSO_PROD_SEQ;

BEGIN
/* ******************* SAVE PARENT INFORMATION *********** */
ASSEM_ITEM := MY_ITEM;
ASSEM_REV  := MY_REVISION;
ASSEM_LLC  := MY_LLC;
ASSEM_NET_SEQ := MY_NET_SEQ;
ASSEM_PQX     := MY_PQX;
ASSEM_TYPE    := MY_MPS_TYPE;

FOR PCF IN CF_CUR LOOP
   REM_COMPL_QTY      := PCF.COMPLETE_QTY + PCF.SCRAP_QTY;
   IF PCF.ORD_QTY > (PCF.COMPLETE_QTY + PCF.SCRAP_QTY) THEN
/* ************* PROCESS PRODUCTION DELIVERY FOR ASSEMBLY ************* */
        FOR SCF IN CF_PROD_CUR(PCF.SALES_CCN,PCF.SO,PCF.SO_LINE) LOOP
           MY_ITEM            := ASSEM_ITEM;
           MY_REVISION        := ASSEM_REV;
            MY_LLC             := ASSEM_LLC;
            MY_NET_SEQ         := ASSEM_NET_SEQ;
            MY_PQX             := ASSEM_PQX;
            MY_MPS_TYPE        := ASSEM_TYPE;
           MY_ORD_QTY := 0;
            IF REM_COMPL_QTY <= 0 THEN
                MY_ORD_QTY := SCF.QTY;
            ELSE
                REM_COMPL_QTY := REM_COMPL_QTY - SCF.QTY;
               IF REM_COMPL_QTY < 0 THEN
                   MY_ORD_QTY := (0 - REM_COMPL_QTY);
                END IF;
           END IF;
           IF MY_ORD_QTY > 0 THEN
              MY_DOCK_DEL_DATE   := SCF.DT_;
              MY_DUE_DATE        := MRGENU_DUE_DATE;
              MY_SOURCE          := 'CSO';
              MY_REFERENCE       := PCF.SO;
             MY_REF_LINE        := PCF.SO_LINE;
             MY_SCHED_CODE      := 'B';
              MY_RTNG_USED       := ' ';
              MY_START_DATE      := SCF.START_DATE;
                 MY_MOVE_FLAG := ' ';
             MRGENU_MRGENREP;
               MY_MOVE_FLAG       := PCF.MOVABLE;
             MY_WO_ORD_QTY      := 0;
              MY_ASSEM           := ' ';
              MY_ASSEM_REVISION  := ' ';
              MRGENU_ADD_NET_DET;

-- jni 03/12/2001 - mrd 257

   IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
      mrgenu_past_exc;
   END IF;

           END IF;
       END LOOP;
   END IF;
/* ***************** PROCESS CSO BOM **************** */
   FOR CFB IN CFBOM_CUR(PCF.SALES_CCN,PCF.SO,PCF.SO_LINE) LOOP
      MY_ITEM    := CFB.OPTION_ID;
      MY_REVISION := CFB.OPTION_REV;
      BOM_ISSUE_QTY := CFB.ISSUE_QTY + CFB.COMMIT_QTY;
/* **************** PROCESS PRODUCTION DEILVERY FOR COMPONENTS ************** */
       FOR CFBP IN CFB_PROD_CUR(PCF.SALES_CCN,PCF.SO,PCF.SO_LINE) LOOP
          BOM_COMP_QTY := ROUND(CFB.COMP_QTY * CFBP.QTY / (1 - (CFB.COMP_SHRINK_PCT / 100)),4);
          IF BOM_ISSUE_QTY >= BOM_COMP_QTY THEN
              BOM_ISSUE_QTY := BOM_ISSUE_QTY - BOM_COMP_QTY;
              BOM_COMP_QTY := 0;
          ELSE
             BOM_COMP_QTY := BOM_COMP_QTY - BOM_ISSUE_QTY;
             BOM_ISSUE_QTY := 0;
          END IF;
           IF BOM_COMP_QTY > 0 THEN
             MY_ORD_QTY := BOM_COMP_QTY;
                IF PCF.GRP_REPETITIVE = 'Y' THEN
                        MY_ORD_QTY := MY_ORD_QTY - GV_RESV_QTY;
                END IF;
              MY_DOCK_DEL_DATE := NULL;
              MY_DUE_DATE := BOM_DUE_DATE(CFBP.START_DATE,CFB.LTO);
             MY_SOURCE := 'CSO';
             IF MY_MODULE != 'MRP' OR CFB.MASTSCHED != 'Y' THEN
                MY_REFERENCE := PCF.SO;
               MY_REF_LINE  := PCF.SO_LINE;
                MY_MOVE_FLAG := ' ';
                MY_ASSEM     := ASSEM_ITEM;
               MY_ASSEM_REVISION := ASSEM_REV;
               MY_LLC := LPAD(TO_CHAR(CFB.LLC),3,'0');
               IF MY_ORD_QTY > 0 THEN
                    MY_PQX := 'Q' ;
               ELSE
                    MY_PQX := 'N';
                END IF;
               NEXT_DET_SEQ ;
               MY_NET_SEQ  := LPAD(TO_CHAR(MY_LAST_NET_SEQ),g_seq_len);
               IF MY_MODULE = 'MPS' AND CFB.PLANNED = 'Y' AND ASSEM_TYPE = 'CUR' THEN
                    MY_MPS_TYPE := 'CPO';
               END IF;
               MY_SCHED_CODE := ' ';
               MY_RTNG_USED  := 'C';
               MY_START_DATE := NULL;
                MY_WO_ORD_QTY := 0;
               MRGENU_ADD_NET_DET;
               IF MY_MPS_TYPE != 'CPO' THEN
                        MRGENU_ADD_HDR_COMP(MY_LLC,CFB.OPTION_ID,CFB.OPTION_REV,
                                            MY_ORD_QTY,MY_DUE_DATE);
                END IF;
             END IF;
          END IF;
       END LOOP;
/* ************ RESTORE PARENT INFORMATION ************* */
      MY_ITEM            := ASSEM_ITEM;
       MY_REVISION        := ASSEM_REV;
      MY_LLC             := ASSEM_LLC;
      MY_NET_SEQ         := ASSEM_NET_SEQ;
      MY_PQX             := ASSEM_PQX;
      MY_MPS_TYPE        := ASSEM_TYPE;
    END LOOP;
END LOOP;
/* ************ RESTORE PARENT INFORMATION ************* */
MY_ITEM := ASSEM_ITEM ;
MY_REVISION := ASSEM_REV;
MY_LLC  := ASSEM_LLC;
MY_NET_SEQ := ASSEM_NET_SEQ;
MY_PQX     := ASSEM_PQX;
MY_MPS_TYPE := ASSEM_TYPE;

END MRGENU_CF;


/**************************************************************************/
/* Transfer Order Demand                                                  */
/**************************************************************************/


/*PROCEDURE MRGENU_XFRD IS
v_date_set  VARCHAR2(1);
CURSOR XFRD_CUR(p_date_set VARCHAR2 default ' ') IS
    SELECT A.XFR_ORDER_NUM, A.XFR_ORDER_LINE,
        NVL(DECODE(p_date_set,'1',a.sched_ship_date, '2',b.plan_sched_ship_date, '3',b.firm_sched_ship_date,
                       '4',b.prom_sched_ship_date,a.sched_ship_date),a.sched_ship_date) sched_ship_date,
                   NVL(DECODE(p_date_set,'1',a.sched_ship_time, '2',b.plan_sched_ship_time, '3',b.firm_sched_ship_time,
                   '4',b.prom_sched_ship_time,a.sched_ship_time),a.sched_ship_time) sched_ship_time,
        A.REQUESTED_QTY, A.RECEIVED_QTY, A.SHIPPED_QTY, A.COMMIT_QTY, A.CANC_QTY
        FROM XFR_LINE A ,XFRLNADD B
        WHERE   (A.SOURCE_CCN = MY_CCN)                       AND
                (A.SOURCE_MAS_LOC = MY_MAS_LOC)               AND
                (A.ITEM = MY_ITEM)                            AND
                (A.REVISION = MY_REVISION)                    AND
                (A.REQUESTED_QTY - A.RECEIVED_QTY - A.SHIPPED_QTY - A.CANC_QTY - A.COMMIT_QTY != 0) AND
                (NVL(DECODE(p_date_set,'1',a.sched_ship_date, '2',b.plan_sched_ship_date, '3',
                    b.firm_sched_ship_date,'4',b.prom_sched_ship_date,a.sched_ship_date),
                    a.sched_ship_date) <= MY_PLAN_THRU_DATE)  AND
                (b.XFR_ORDER_NUM  = a.XFR_ORDER_NUM)          AND
                (B.XFR_ORDER_LINE = a.XFR_ORDER_LINE)
        ORDER BY A.XFR_ORDER_NUM, A.XFR_ORDER_LINE  ;*/

PROCEDURE MRGENU_XFRD IS
CURSOR XFRD_CUR IS SELECT      A.XFR_ORDER_NUM,
                               A.XFR_ORDER_LINE,
                               A.SCHED_SHIP_DATE,A.SCHED_SHIP_TIME,-- PRD 1026
                               A.REQUESTED_QTY,
                               A.RECEIVED_QTY,
                               A.SHIPPED_QTY,
                                         A.COMMIT_QTY,
                               A.CANC_QTY
        FROM XFR_LINE A
        WHERE   (A.SOURCE_CCN = MY_CCN) AND
                        (A.SOURCE_MAS_LOC = MY_MAS_LOC) AND
                        (A.ITEM = MY_ITEM) AND
                        (A.REVISION = MY_REVISION) AND
                        (A.REQUESTED_QTY - A.RECEIVED_QTY - A.SHIPPED_QTY -
                         - A.CANC_QTY - A.COMMIT_QTY != 0) AND
                        (A.SCHED_SHIP_DATE <= MY_PLAN_THRU_DATE)
        ORDER BY A.XFR_ORDER_NUM, A.XFR_ORDER_LINE
        ;


BEGIN
FOR I IN XFRD_CUR LOOP
          U_Rescom('XFR',MY_CCN,MY_MAS_LOC,I.XFR_ORDER_NUM,I.XFR_ORDER_LINE,' ',GV_RESV_FLAG,GV_RESV_QTY);
        MY_ORD_QTY := (I.REQUESTED_QTY - I.RECEIVED_QTY - I.SHIPPED_QTY - I.COMMIT_QTY - GV_RESV_QTY
                                                  - I.CANC_QTY);
        MY_DOCK_DEL_DATE := NULL;
        my_lt_in_hrs     := ' '; -- PRD 1026
        My_due_time     := i.sched_ship_time; -- PRD 1026
        MY_DUE_DATE     := Cal_Date(MY_CCN,I.SCHED_SHIP_DATE,0,MY_WRKD_TYPE);
        MY_SOURCE := 'XFR';
        MY_REFERENCE := I.XFR_ORDER_NUM;
        MY_REF_LINE := I.XFR_ORDER_LINE;
        MY_MOVE_FLAG := '';
        MRGENU_MRGENREQ;
        MRGENU_ADD_NET_DET;
END LOOP;
END MRGENU_XFRD;

/**************************************************************************/
/* Transfer Order Supply                                                  */
/**************************************************************************/

PROCEDURE MRGENU_XFRS IS
CURSOR XFRS_CUR IS SELECT
        A.XFR_ORDER_NUM,
        A.XFR_ORDER_LINE,
        A.SCHED_REC_DATE,
        A.REQUESTED_QTY,
        A.RECEIVED_QTY,
        A.SHIPPED_QTY,
        A.CANC_QTY,
        A.MOVABLE,
        A.UM_SCALAR
        FROM XFR_LINE A
        WHERE   (A.TO_CCN = MY_CCN)               AND
                (A.TO_MAS_LOC = MY_MAS_LOC)       AND
                (a.to_ccn_item = my_item)         AND -- PRD 1026
                (a.to_ccn_revision = my_revision) AND
                (A.REQUESTED_QTY - A.RECEIVED_QTY - A.CANC_QTY != 0) AND
                (A.SCHED_REC_DATE <= MY_PLAN_THRU_DATE)
        ORDER BY A.XFR_ORDER_NUM, A.XFR_ORDER_LINE
        ;
BEGIN
FOR I IN XFRS_CUR LOOP
        MY_ORD_QTY := (I.REQUESTED_QTY - I.RECEIVED_QTY - I.CANC_QTY);
        MY_ORD_QTY := ROUND(MY_ORD_QTY*I.UM_SCALAR,4);
        MY_DOCK_DEL_DATE := I.SCHED_REC_DATE;
        MY_DUE_DATE     := MRGENU_DUE_DATE;
        MY_SOURCE := 'XFR';
        MY_REFERENCE := I.XFR_ORDER_NUM;
        MY_REF_LINE := I.XFR_ORDER_LINE;
        MY_MOVE_FLAG := I.MOVABLE;
        MRGENU_MRGENREP;
        MRGENU_ADD_NET_DET;
-- jni 03/12/2001 - mrd 257

   IF gv_past_due_exc = 'Y' AND my_due_date BETWEEN gv_past_due_date AND my_as_of - 1 THEN
      mrgenu_past_exc;
   END IF;

END LOOP;

END MRGENU_XFRS;

-- jni 02/19/2001 - mrd 257

PROCEDURE mrgenu_past_exc IS

BEGIN

   my_last_exc_seq := my_last_exc_seq + 1;
   INSERT INTO MRP_EXC(CCN, mps_type, mrp_cycle_id, ITEM, revision, mrp_exc_date, mrp_exc_seq, type_,
      pr_rs_date, dock_del_date, ord_qty, source, MAS_LOC, order_num, order_line, mrp_llc,order_del_num)
   VALUES(my_ccn, my_mps_type, my_cycle, my_item, my_revision, my_due_date, LPAD(TO_CHAR(exc_seq.NEXTVAL),6),
      'PAST', my_as_of, my_dock_del_date, my_ord_qty, my_source, my_mas_loc, my_reference, my_ref_line, my_llc,
    nvl(my_order_del_num,' '));

END mrgenu_past_exc;

-- end addition

PROCEDURE CHECK_LOCK(P_CCN MRP_CYC.CCN%TYPE
                    ,P_MPS_TYPE MRP_CYC.MPS_TYPE%TYPE
                    ,P_CYCLE MRP_CYC.MRP_CYCLE_ID%TYPE
                    )
IS

  V_DUMMY_DATE    DATE;
  BUSY  EXCEPTION ;
  PRAGMA EXCEPTION_INIT( BUSY , -54);   -- Locked

BEGIN
  SELECT EXP_DATE INTO V_DUMMY_DATE
  FROM MRP_CYC
  WHERE (CCN = P_CCN)
    AND (MPS_TYPE = P_MPS_TYPE)
    AND (MRP_CYCLE_ID = P_CYCLE)
  FOR UPDATE NOWAIT ;

EXCEPTION
  WHEN BUSY THEN
    Smp_Package.EXCEPTION_PROCEDURE(Glovia.cyc_running);
END CHECK_LOCK;

PROCEDURE SYNCH_BUILD IS
V_OPEN  NUMBER;
--JSC synchronize build completion and start netting
    BEGIN
        COMMIT;
        IF MY_PROC_SEQ != 1 THEN
        UPDATE MRP_JOB SET  BUILD_STOP_DATE = SYSDATE,
                            BUILD_STOP_TIME  = TO_CHAR(SYSDATE, G_TIME_FMT) ,
                            TOT_CNT = 0
        WHERE ROWID = G_JOB_ROWID ;
        COMMIT;
        END IF;
        IF MY_TOT_PROC >  1 THEN
                LOOP
                 MY_FAILED := Smp_Package.CHECK_ABORTED(MY_CCN,
                                                            MY_MPS_TYPE, MY_CYCLE) ;
                 IF MY_FAILED = 'Y' THEN
                     Smp_Package.EXCEPTION_PROCEDURE(Glovia.other_crash ) ; -- abnormal exit
                 END IF ;
                 SELECT  COUNT(*)  INTO MY_FINISHED
                 FROM MRP_JOB
                 WHERE  BUILD_STOP_DATE IS NOT NULL
                      AND CCN = MY_CCN
                      AND  MPS_TYPE = MY_MPS_TYPE
                      AND   MRP_CYCLE_ID = MY_CYCLE ;
                    V_OPEN := MY_TOT_PROC - MY_FINISHED;
                    IF MY_PROC_SEQ = 1 THEN
                        V_OPEN := V_OPEN - 1;
                    END IF;
                IF V_OPEN = 0 THEN
                        EXIT ;
                ELSE
                				------------------------------------- 2010/07/30 DEL - START
                        --SYS.DBMS_LOCK.SLEEP(5) ;
                				------------------------------------- 2010/07/30 DEL - END
                				------------------------------------- 2010/07/30 START - START
                        SYS.DBMS_LOCK.SLEEP(1) ;
                				------------------------------------- 2010/07/30 START - END
                END IF ;
             END LOOP ;
         END IF ;
        IF MY_PROC_SEQ = 1 THEN
                UPDATE MRP_JOB  SET MAX_LLC =
                        ( SELECT MAX(MRP_LLC )  FROM NET_HDR
                           WHERE  CCN = MY_CCN
                                         AND  MPS_TYPE = MY_MPS_TYPE
                                     AND   MRP_CYCLE_ID = MY_CYCLE )
                WHERE  CCN = MY_CCN
                         AND  MPS_TYPE = MY_MPS_TYPE
                     AND   MRP_CYCLE_ID = MY_CYCLE ;

                        UPDATE MRP_JOB SET  BUILD_STOP_DATE = SYSDATE,
                            BUILD_STOP_TIME  = TO_CHAR(SYSDATE, G_TIME_FMT) ,
                            TOT_CNT = 0
                        WHERE ROWID = G_JOB_ROWID ;
            /*    update net_det b set mas_loc_type = ( -- PRD 32517 bug fixed
                    select mas_loc_type from mrenthdr x
                    where b.ccn = x.ccn and b.mps_type = b.mps_type and b.mrp_cycle_id = x.mrp_cycle_id
                          and b.item = x.item and b.revision = x.revision and b.mas_loc = x.mas_loc)
                where b.ccn = my_ccn and b.mps_type = my_mps_type  and b.mrp_cycle_id = my_cycle
                and b.mas_loc_type != g_4_null ;*/

           COMMIT ;
        END IF ;
END SYNCH_BUILD;


FUNCTION get_mas_loc_type RETURN VARCHAR2 IS
v_mas_loc_type VARCHAR2(1);
BEGIN
--16343soln start
/*
   BEGIN
      SELECT 'D' INTO v_mas_loc_type
      FROM item_alc a
      WHERE a.ccn = my_ccn AND a.item = my_item AND a.revision = my_revision AND a.target_mas_loc = my_mas_loc
      AND ROWNUM =  1 ;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
          v_mas_loc_type := 'S';
   END;

*/
 v_mas_loc_type := 'S';

 IF g_mloc_arr.EXISTS(1) THEN
 FOR i IN g_mloc_arr.first..g_mloc_arr.last LOOP
     IF (g_mloc_arr.EXISTS(i) AND g_mloc_arr(i) = my_mas_loc ) THEN
      v_mas_loc_type := g_mloc_type(i) ;
    EXIT ;
   END IF;
 END LOOP ;
 END IF;

--16343soln end

 RETURN v_mas_loc_type;

END get_mas_loc_type;

--16343soln start
PROCEDURE set_mas_loc_type IS

CURSOR mloc_type_cur IS

SELECT LEVEL,a.target_mas_loc,a.source_mas_loc,
       DECODE(LEVEL,1,'D',2,'E',3,'F',4,'G',5,'H',6,'I',7,'J',8,'K',9,'L',10,'M',
            11,'N',12,'O',13,'P',14,'Q',15,'R','S') mas_loc_type
  FROM ITEM_ALC a
  WHERE a.ccn = my_ccn
START WITH
   a.CCN = my_ccn AND a.ITEM = my_item AND a.revision = my_revision
   AND 0 = (SELECT COUNT(*)
            FROM ITEM_ALC b
            WHERE b.CCN = a.CCN AND b.ITEM = a.ITEM AND b.revision = a.revision AND a.target_mas_loc = b.source_mas_loc and a.ccn = b.source_ccn)
CONNECT BY  a.CCN = PRIOR a.source_ccn AND a.ITEM = my_item AND a.revision = my_revision AND a.target_mas_loc = PRIOR a.source_mas_loc ;

j   PLS_INTEGER;
BEGIN
j := 1 ;
FOR i IN mloc_type_cur
LOOP

   g_mloc_arr(j) := i.target_mas_loc ;
   g_mloc_type(j) := i.mas_loc_type ;
   j := j + 1 ;

END LOOP ;
END set_mas_loc_type ;
--16343soln end

FUNCTION get_mrentalc_row(p_ccn MRENTALC.CCN%TYPE,p_mas_loc MRENTALC.MAS_LOC%TYPE,
   p_item MRENTALC.ITEM%TYPE,p_revision MRENTALC.revision%TYPE,p_date DATE,p_wc MRENTALC.WC%TYPE,
   p_row OUT MRENTALC%ROWTYPE ) RETURN BOOLEAN IS
v_row MRENTALC%ROWTYPE;
CURSOR  cur_mrent  IS
SELECT   *
FROM  MRENTALC
WHERE CCN = p_ccn AND ITEM = p_item AND   revision = p_revision
   AND MAS_LOC = p_mas_loc AND  MRENTALC_EFFBEG_DATE <= p_date
ORDER BY mrentalc_effbeg_date DESC;
v_found BOOLEAN := FALSE;
BEGIN
    --dbms_output.put_line(p_date);

    FOR i IN cur_mrent
    LOOP
      p_row := i;
      v_found := TRUE;
      EXIT;
   END LOOP;
   RETURN v_found;
END get_mrentalc_row;

/*
*******************************************************
        PROCEDURE WHICH DELETES,
                CALLS MRGEN2U,
                CALLS MRGENU,
          CALLS MREXPLU.
         TO PROVIDE ONE COMMON INTERFACE FOR
        WHOLE MRP/MPS PROCESS
*******************************************************
*/
PROCEDURE MRP_MPS(
  P_CCN           NET_DET.CCN%TYPE,
  P_MPS_TYPE      NET_DET.MPS_TYPE%TYPE,
  P_CYCLE         NET_DET.MRP_CYCLE_ID%TYPE,
  P_PROCESS_ID    S_FCOND.PROCESS_ID%TYPE,
  P_BASE_DAY      VARCHAR2)
IS
  V_NUM_PROCS     NUMBER := 0;
BEGIN

  /* ********* DELETE THE CYCLE ********** */
  CHECK_LOCK(P_CCN, P_MPS_TYPE, P_CYCLE);

  Smp_Package.CHECK_RUNNING( P_CCN, P_MPS_TYPE, P_CYCLE ) ;

  MRGENU_DELETE(P_CCN,  P_MPS_TYPE, P_CYCLE);

  COMMIT;

  CHECK_LOCK(P_CCN, P_MPS_TYPE, P_CYCLE);

  /* *********** IF MRP RUN CALL MRGEN2U TO PROCESS NSD ORDERS ********* */

  -- ---if P_MPS_TYPE = ' ' then
  Mrgen2u.MRGEN2U_CYC(P_CCN,P_MPS_TYPE,P_CYCLE,P_PROCESS_ID);
  -- ---end if;

  /* ************* ACCUMULATE DEMAND AND SUPPLIES ************* */
  /****** PROCESS DEMANDS AND SUPPLIES, DO NETIING AND GENERATE CPOS ***** */

  -- 2009/10/22 CR)TAKEUCHI DEL-START V01.001
  --Smp_Package.SPAWN_JOB(P_CCN,P_MPS_TYPE, P_CYCLE, P_PROCESS_ID,P_BASE_DAY,V_NUM_PROCS ) ;
  -- 2009/10/22 CR)TAKEUCHI DEL-END   V01.001

  -- 2009/10/22 CR)TAKEUCHI ASS-START V01.001
  C_B0504Q.SPAWN_JOB(p_ccn, p_mps_type, p_cycle, p_process_id, p_base_day, v_num_procs) ;
  -- 2009/10/22 CR)TAKEUCHI ADD-END   V01.001

  IF V_NUM_PROCS = 1 THEN
    NULL;

    -- 2009/10/22 CR)TAKEUCHI DEL-START V01.001
    --mrgenu.MRGENU_CYC(P_CCN,P_MPS_TYPE,P_CYCLE,P_PROCESS_ID,P_BASE_DAY,1,1);
    -- 2009/10/22 CR)TAKEUCHI DEL-END   V01.001
    -- 2009/10/22 CR)TAKEUCHI ASS-START V01.001
    C_B0502Q.MRGENU_CYC(p_ccn,p_mps_type,p_cycle,p_process_id,p_base_day,1,1);
    -- 2009/10/22 CR)TAKEUCHI ADD-END   V01.001
  END IF;

EXCEPTION
  WHEN OTHERS THEN
    Smp_Package.CRASHED(G_JOB_ROWID , SQLERRM);
  END MRP_MPS;
END C_B0502Q;
/
