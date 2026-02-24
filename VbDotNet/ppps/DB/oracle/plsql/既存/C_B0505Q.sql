-- Last Modified by EReyes for 24636soln. 3/11/2008
-- Last Modified by EReyes for 24064soln. 1/3/2008
-- Last Modified by Cheema for no subs bug . 12/26/07
-- Last Modified by EReyes for 23731soln ---   cannot convert CPO for phantom spare items. -- 09/13/2007
-- Last Modified by EReyes for 22305soln ---   MRE generate unnecessary PR conversion information. -- 06/11/2007
-- Last Modified by EReyes for 22227soln ---   MPS does not pass demand info to MRP for entity item -- 04/19/2007
-- Last Modified by EReyes for 20326soln. 11/17/2006
-- Last Modified by EReyes add condition in UPDATE of PSI_REQ. 08/11/2006
-- Last Modified by EReyes change EGSBEXCL  to egsubxcl, 19799soln, 9279soln 07/10/2006
-- Last modified by J S Cheema on 06/18/2006 for Solution 20485 - Additional Lead Time adjustments
-- Last Modified by EReyes for 19797soln  ---  May 18, 2006
-- Last Modified by J S Cheema for PRD 1026 ---  Substitutes  -- Feb 2006
-- Last Modified by J S Cheema for PRD 1134 ---  Removal of MRE hierarchy restrictions -- Sept 2005
-- Modified by E Reyes on 08/03/2005 for PRD 1113
-- Modified by J S Cheema for PRD 32517 ---  netting multiple ML(s) for non-entity items also
/**************************************
   PACKAGE SPECIFICATION
**************************************/
CREATE OR REPLACE PACKAGE C_B0505Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   :
  概要   : (MREXPLUをカスタマイズ)
           ・CPO作成時に予算単位をUSER_ALPHA1にセットする
           ・購買品の発注日計算を内作と同じロジックとする。
  名前   : C_B0505Q
  履歴   :
    2009-12-10  CR)TAKEUCHI  新規作成
*******************************************************************************/

  PROCEDURE MREXPLU_MAIN(
    P_CCN            net_hdr.CCN%TYPE,
    P_MPS_TYPE       net_hdr.MPS_TYPE%TYPE,
    P_CYCLE          net_hdr.MRP_CYCLE_ID%TYPE,
    P_BASE_DAY       VARCHAR2,
    P_TOT_PROC       NUMBER,
    P_PROC_SEQ       NUMBER,
    P_ROWID          ROWID );

  FUNCTION   next_det_seq  RETURN VARCHAR2;

END C_B0505Q;
/
show errors
/*
********************************************
      PACKAGE BODY
********************************************
*/
CREATE OR REPLACE PACKAGE BODY C_B0505Q AS
/*
**********************************************
       DECALRE GLOBAL VARIABLES
**********************************************
*/
  --JSC
  MY_TOT_PROC             NUMBER;
  MY_PROC_SEQ             NUMBER;
  MY_HDR_ROW_COUNT        NUMBER;
  MY_FINISHED             NUMBER;
  MY_LLC_NUM              NUMBER;
  MY_MAX_LLC              NUMBER;
  MY_FAILED               CHAR(1) ;
  G_JOB_ROWID             ROWID ;
  G_TIME_FMT              CONSTANT      VARCHAR2(8) := 'HH24MISS' ;
  PROIV_NULL              CONSTANT CHAR(1) := ' ';
  MY_CCN                  net_det.CCN%TYPE;
  MY_MPS_TYPE             net_det.MPS_TYPE%TYPE;
  MY_CYCLE                net_det.MRP_CYCLE_ID%TYPE;
  MY_LLC                  net_det.MRP_LLC%TYPE;
  MY_ITEM                 net_det.ITEM%TYPE;
  MY_REVISION             net_det.REVISION%TYPE;
  MY_HDR_LAST_SEQ         net_hdr.MRP_LAST_NET_SEQ%TYPE;
  MY_FOR_DEM              mrp_cyc.MPS_FORECAST_DEMAND%TYPE;
  MY_REQ_QTY              net_hdr.MRP_REM_REQ_QTY%TYPE;
  MY_COST_METHOD          item_ccn.COST_METHOD%TYPE;
  S_NOT_SCRAP_PCT         NUMBER;
  MY_ON_ORD_QTY           net_hdr.MRP_REM_ON_ORD_QTY%TYPE;
  S_VISIBILITY            DATE;
  S_PLAN_HOR_NET_AVAIL    net_det.ORD_QTY%TYPE;
  MY_PHANTOM              item_ccn.PHANTOM%TYPE;
  MY_SPARE                item_ccn.SPARE%TYPE;
  MY_PLAN_FENCE_DATE      DATE;
  MY_BASE_DAY             NUMBER;
  MY_AS_OF_DATE           mrp_cyc.AS_OF_DATE%TYPE;
  MY_DELPOL_DAYS          net_hdr.MRP_DELPOL_DAYS%TYPE;
  MY_DATA_FOR_PO          net_hdr.MRP_DATA_FOR_PROJ_PO%TYPE;
  MY_ORDER_QTY            net_hdr.ORD_QTY%TYPE;
  MY_ORD_QTY_MULT         net_hdr.ORD_QTY_MULT%TYPE;
  MY_MAKE                 net_hdr.MAKE%TYPE;
  MY_MAT_SUPPLY           item_ccn.MAT_SUPPLY%TYPE := ' ';
  MY_SUB_LT               net_hdr.FIX_LT%TYPE;
  MY_FIX_LT               net_hdr.FIX_LT%TYPE;
  MY_VAR_LT               net_hdr.VAR_LT%TYPE;
  MY_DTS_LT               net_hdr.FIX_LT%TYPE;
  MY_WRKD_TYPE            WRK_CALD.WRKD_TYPE%TYPE;
  MY_REVIEW_DATE          DATE;
  MY_PLAN_EXC             mrp_cyc.PLAN_EXC%TYPE;
  MY_LAST_EXC_SEQ         net_hdr.MRP_LAST_EXC_SEQ%TYPE;
  MY_ITEM_CPO_TYPE        net_hdr.CPO_AUTO_CONV_TYPE%TYPE;
  MY_REV_TIME             mrp_cyc.REV_TIME%TYPE;
  MY_ORDPOL_DAYS          net_hdr.MRP_ORDPOL_DAYS%TYPE;
  MY_MODULE               VARCHAR2(3);
  MY_DEM_FENCE            DATE;
  S_RS_CAN_MSGS           CHAR;
  MY_RESCH_IN_EXC         mrp_cyc.RESCH_IN_EXC%TYPE;
  S_RSIN_DAYS             NUMBER;
  S_RSOUT_DAYS            NUMBER;
  MY_RESCH_OUT_EXC        mrp_cyc.RESCH_OUT_EXC%TYPE;
  S_RSOUT_FIRM_PER_DATE   DATE;
  MY_CANCEL_EXC           mrp_cyc.CANCEL_EXC%TYPE;
  MY_OVER_EXC             mrp_cyc.OVSTK_EXC%TYPE;
  MY_TERM                 S_CFMLLC.TERM%TYPE;
  MY_ORDER_LINE           MRP_EXC.ORDER_LINE%TYPE;
  MY_ISUP_TYPE            MRP_EXC.ISUP_TYPE%TYPE;
  MY_ORDER_TYPE           MRP_EXC.ORDER_TYPE%TYPE;
  -- jni 02/19/2001 - MRD 257
  gv_past_due_exc         mrp_cyc.past_due_exc%TYPE;
  gv_past_due_days        mrp_cyc.past_due_days%TYPE;
  gv_past_due_date        DATE;
  g_low_date              DATE;
  --MRD 772
  g_4_null      CONSTANT  VARCHAR2(1) := ' ';
  g_queue_size  CONSTANT  PLS_INTEGER := 280;
  g_high_qty    CONSTANT  net_det.ord_qty%TYPE := 9999999999999999;-- 16 9's
  g_high_date   CONSTANT DATE := TO_DATE('12312073','MMDDYYYY');
  g_999_llc     CONSTANT NUMBER := '999';
  g_all_rows    CONSTANT VARCHAR2(10) := 'ALL';
  g_ml_only     CONSTANT VARCHAR2(10) := 'ML_ONLY';
  g_proiv_date_offset    CONSTANT NUMBER := 2378496;
  g_seq_len     CONSTANT NUMBER := 15;--mrp_net_seq width
  g_xml_messages         VARCHAR2(1) := ' ';
  g_rem_on_non_move_qty  NUMBER := 0;
  -- PRD 1026
  TYPE net_det_typ IS RECORD(
        due_date            net_det.due_date%TYPE,
        pqx                 net_det.pqx%TYPE ,
        source              net_det.source%TYPE,
        mrp_net_seq         net_det.mrp_net_seq%TYPE,
        ord_qty             net_det.ord_qty%TYPE,
        dock_del_date       net_det.dock_del_date%TYPE,
        next_assem          net_det.next_assem%TYPE,
        reference           net_det.reference%TYPE,
        ref_line            net_det.ref_line%TYPE,
        move_flag           net_det.move_flag%TYPE := ' ',-- in XFR rows indicates processed
        mas_loc             net_det.mas_loc%TYPE,
        order_type          net_det.order_type%TYPE,
        pegged              net_det.pegged%TYPE:= ' ',
        wc                  net_det.wc%TYPE ,
        row_id              ROWID := NULL,
        cpo_type            net_det.cpo_auto_conv_type%TYPE,
        start_date          DATE,
        location            net_det.location%TYPE,
        mas_loc_type        net_det.mas_loc_type%TYPE,
        aps_dates_sync      net_det.aps_dates_sync%TYPE,
        net_avail_qty       net_det.net_avail_qty%TYPE,
        ent_net_avail_qty   net_det.ent_net_avail_qty%TYPE,
        order_del_num       net_det.order_del_num%TYPE, -- prd1113,
        due_time            net_det.due_time%TYPE,          --- PRD 1026
        dock_del_time       net_det.due_time%TYPE,
        start_time          net_det.due_time%TYPE,
        allow_substitute    net_det.allow_substitute%TYPE,
        cus_buy_loc         net_det.cus_buy_loc%TYPE,
        demand_customer     net_det.demand_customer%TYPE,
        sub_bom_useq        net_det.sub_bom_useq%TYPE,
        sub_priority_asc    net_det.sub_priority_asc%TYPE,
        next_assem_revision net_det.next_assem_revision%TYPE,
        sub_excl_grp        net_det.sub_excl_grp%TYPE,
        sub_exc_grp         net_det.sub_exc_grp%TYPE
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
        ,budget_group        net_det.user_alpha1%TYPE
        -- 2009/10/22 CR)TAKEUCHI ADD - END
        );
  TYPE net_det_typ_old IS RECORD(
        due_date       net_det.due_date%TYPE,
        pqx            net_det.pqx%TYPE ,
        source         net_det.source%TYPE,
        mrp_net_seq    net_det.mrp_net_seq%TYPE,
        ord_qty        net_det.ord_qty%TYPE,
        dock_del_date  net_det.dock_del_date%TYPE,
        next_assem     net_det.next_assem%TYPE,
        reference      net_det.reference%TYPE,
        ref_line       net_det.ref_line%TYPE,
        move_flag      net_det.move_flag%TYPE := ' ',-- in XFR rows indicates processed
        mas_loc        net_det.mas_loc%TYPE,
        order_type     net_det.order_type%TYPE,
        pegged         net_det.pegged%TYPE:= ' ',
        wc             net_det.wc%TYPE ,
        row_id          ROWID := NULL,
        cpo_type       net_det.cpo_auto_conv_type%TYPE,
        start_date     DATE,
        location       net_det.location%TYPE,
        mas_loc_type   net_det.mas_loc_type%TYPE,
        aps_dates_sync net_det.aps_dates_sync%TYPE,
        net_avail_qty  net_det.net_avail_qty%TYPE,
        ent_net_avail_qty net_det.ent_net_avail_qty%TYPE,
        order_del_num      net_det.order_del_num%TYPE); -- prd1113

  TYPE net_det_curtyp  IS REF CURSOR RETURN net_det_typ;
  TYPE net_det_tabtyp  IS TABLE OF net_det_typ INDEX BY BINARY_INTEGER ;
  TYPE date_array      IS TABLE OF DATE        INDEX BY BINARY_INTEGER;
  TYPE char_array      IS TABLE OF VARCHAR2(20)INDEX BY BINARY_INTEGER;
  TYPE qty_array       IS TABLE OF NUMBER      INDEX BY BINARY_INTEGER;
  g_base_date_arr     date_array;
  g_null_char_arr     char_array;
  g_mas_loc_arr       char_array;
  g_mas_loc_s_or_d    char_array;
  g_ord_qty_arr       qty_array;
  g_req_qty_arr       qty_array;
  g_beg_avail_arr     qty_array;
  g_null_qty_arr      qty_array ;
  g_arr               net_det_tabtyp;
  g_net_det_null_row  net_det_typ;
  -- MRD 835 bug(2)
  g_save_req_qty_arr        qty_array;
  g_plan_horiz_net_avail    qty_array;
  g_ml_maxstk               item_ccn.maxstock%TYPE;
  g_ent_maxstk              item_ccn.maxstock%TYPE;
  g_source_ccn              ccn.ccn%TYPE;
  g_source_ml               mas_loc.mas_loc%TYPE;
  g_xfr_date                DATE;
  g_cpo_conv_type           net_hdr.cpo_auto_conv_type%TYPE;
  g_cpo_added               BOOLEAN;
  g_by_entity               CHAR(1);
  g_mas_loc                 net_det.mas_loc%TYPE;
  g_wc                      net_det.wc%TYPE;
  g_location                net_det.location%TYPE;
  g_supp_resc_aps_sync      mrp_cyc.supp_resc_aps_sync%TYPE;
  my_order_del_num          net_det.order_del_num%TYPE;  --prd1113
  --PRD 1026 New Global Varibales
  --g_due_time       net_det.due_time%TYPE;
  g_high_time CONSTANT      VARCHAR2(8) := '235959';
  g_low_time  CONSTANT      VARCHAR2(8) := '080000'; -- Changed 04/01 FROM 000000

  -- 2010/06/15 CR)TAKEUCHI ADD - SATRT
  --g_defa_wc   CONSTANT      VARCHAR2(1) := ' ';
  -- 2010/06/15 CR)TAKEUCHI ADD - END
  -- 2010/06/15 CR)TAKEUCHI ADD - SATRT
  g_defa_wc                 VARCHAR2(3) := ' ';
  -- 2010/06/15 CR)TAKEUCHI ADD - END


  g_plus      CONSTANT      VARCHAR2(1) := 'Y';-- get a later date FROM u_cal_lt
  g_minus     CONSTANT      VARCHAR2(1) := ' ';
  g_cal       CONSTANT      VARCHAR2(1) := 'Y'; -- use calendar in u_cal_lt
  g_no_cal    CONSTANT      VARCHAR2(1) := ' ';
  g_plan_at_hour            VARCHAR2(1);
  my_lt_in_hrs              VARCHAR2(1);
  v_rsin_in_hrs             VARCHAR2(1);
  v_rsout_in_hrs            VARCHAR2(1);
  g_hrs_lt                  item_ccn.sales_lt%TYPE; -- may not be used
  g_days_lt                 item_ccn.sales_lt%TYPE; -- may not be used
  my_due_time               net_det.due_time%TYPE;
  my_dts_lt_in_hrs          item_ccn.dts_lt_in_hrs%TYPE;
  my_mfg_pick_lt_in_hrs     item_ccn.dts_lt_in_hrs%TYPE;
  my_fix_lt_in_hrs          item_ccn.dts_lt_in_hrs%TYPE;
  my_prep_lt_in_hrs         item_ccn.dts_lt_in_hrs%TYPE;
  my_pull_lt_in_hrs         item_ccn.dts_lt_in_hrs%TYPE;
  my_req_lt_in_hrs          item_ccn.dts_lt_in_hrs%TYPE;
  my_safe_lt_in_hrs         item_ccn.dts_lt_in_hrs%TYPE;
  my_var_lt_in_hrs          item_ccn.dts_lt_in_hrs%TYPE;
  my_lto_in_hrs             item_ccn.dts_lt_in_hrs%TYPE;
  my_mfg_pick_lt            net_hdr.fix_lt%TYPE;
  my_dts_lt_hrs             net_hdr.fix_lt%TYPE;
  my_dts_lt_days            net_hdr.fix_lt%TYPE;
  my_sub_lt_hrs             net_hdr.fix_lt%TYPE;
  my_sub_lt_days            net_hdr.fix_lt%TYPE;
  --my_plan_at_hour         mrp_cyc.plan_at_hour%TYPE;

  TYPE sub_rec_typ is record (
        sub_option      item_sub.sub_option%TYPE,
        sub_item        item_sub.sub_item%TYPE,
        sub_rev         item_sub.sub_rev%TYPE,
        qty_mult        item_sub.qty_mult%TYPE,
        llc             net_det.mrp_llc%TYPE
        );

  TYPE sub_hdr_qty_typ is record (
        demand_qty      net_det.ord_qty%TYPE:= 0 ,
        mov_sup_qty     net_det.ord_qty%TYPE:= 0 ,
        non_mov_sup_qty net_det.ord_qty%TYPE:= 0 ,
        last_cpo_date   date := g_low_date
        );

  TYPE net_hdr_row_typ  IS TABLE OF net_hdr%rowtype index by binary_integer;
  TYPE sub_rec_row_typ  IS TABLE OF sub_rec_typ index by binary_integer;
  g_sub_net_arr_seq               char_array;
  g_sub_net_arr_due_date          date_array;
  g_sub_net_arr_sup_qty           qty_array;
  g_sub_hdr_arr_demand_qty        qty_array;
  g_sub_hdr_arr_mov_sup_qty       qty_array;
  g_sub_hdr_arr_non_mov_sup_qty   qty_array;
  g_sub_hdr_arr_last_cpo_date     date_array;
  g_sub_req_date                  date;
  g_sub_req_qty                   net_det.ord_qty%TYPE;
  g_renetting                     VARCHAR2(1):= ' ';
  g_cyc_substitute                mrp_cyc.cyc_net_substitute%TYPE;
  g_sub_hdr_qty_rec               sub_hdr_qty_typ;
  g_sub_hdr_qty_rec_null          sub_hdr_qty_typ;
  g_parent_allow_sub              VARCHAR2(1):= ' ';
  -- END New Global Variables PRD 1026

  -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
  g_budget_group             VARCHAR2(10) := ' ';
  g_mps_budget_group         VARCHAR2(10) := ' ';
  -- 2009/10/22 CR)TAKEUCHI ADD - END

  PROCEDURE ins_excp(p_exc_date           DATE
                    ,p_excp_type          VARCHAR2
                    ,p_qty                NUMBER
                    ,p_mas_loc            VARCHAR2
                    ,p_new_date           DATE DEFAULT NULL
                    ,p_ord_no             VARCHAR2  DEFAULT g_4_null
                    ,p_dock_date          DATE DEFAULT NULL
                    ,p_source             VARCHAR2 DEFAULT g_4_null
                    ,p_ord_line           VARCHAR2 DEFAULT g_4_null
                    ,p_ord_type           VARCHAR2 DEFAULT g_4_null
                    ,p_loc                VARCHAR2 DEFAULT g_4_null
                    ,p_src_ccn            VARCHAR2 DEFAULT g_4_null
                    ,p_src_ml             VARCHAR2 DEFAULT g_4_null
                    ,p_wc                 VARCHAR2 DEFAULT g_4_null
                    ,p_isup_type          VARCHAR2 DEFAULT g_4_null
                    ,p_order_del_num      VARCHAR2 DEFAULT null --prd1113
                    ,p_mrp_exc_time       VARCHAR2 DEFAULT null
                    ,p_new_time           VARCHAR2 DEFAULT null -- PRD 1026
                    ,p_dock_del_time      VARCHAR2 DEFAULT null);

  -- MRD 772 moved forward declarations FROM specs to body.Nothing to do with MRD 772
  PROCEDURE NET_HDR_PROC;
  PROCEDURE NET_DET_PROC(P_BEG_QTY net_hdr.MRP_BEG_NET_AVAIL_QTY%TYPE);
  -- MRD 772
  -- 1026 g_low_time
  PROCEDURE mrexplu_add_cpo(p_spare_part          CHAR
                           ,p_del_qty             net_det.ord_qty%TYPE
                           ,p_ord_qty             net_det.ord_qty%TYPE
                           ,p_cpo_date            net_det.due_date%TYPE
                           ,p_cpo_ref             net_det.reference%TYPE
                           ,p_cpo_ref_line        net_det.ref_line%TYPE
                           ,p_cpo_source          net_det.source%TYPE
                           ,p_cpo_qty     IN OUT  net_det.ord_qty%TYPE
                           ,p_cpo_type            CHAR
                           ,p_ent_avail_qty       NUMBER DEFAULT 0
                           ,p_new_row        OUT  net_det_typ
                           ,p_cpo_time            VARCHAR2 DEFAULT g_low_time);

  PROCEDURE MREXPLU_DELPOL(D_DUE_DATE net_det.DUE_DATE%TYPE,
                           D_PQX net_det.PQX%TYPE,
                           D_SOURCE net_det.SOURCE%TYPE,
                           D_SEQ net_det.MRP_NET_SEQ%TYPE,
                           D_RANGE net_det.DUE_DATE%TYPE,
                           D_REM_REQ_QTY IN OUT net_det.ORD_QTY%TYPE,
                           D_DEL_QTY IN OUT net_det.ORD_QTY%TYPE,
                           D_REF IN OUT net_det.REFERENCE%TYPE,
                           D_REF_LINE IN OUT net_det.REF_LINE%TYPE,
                           D_CPO_SOURCE IN OUT net_det.SOURCE%TYPE,p_mas_loc VARCHAR2 DEFAULT g_4_null);-- MRD 772

  PROCEDURE MREXPLU_PROC_BOM(B_START_DATE net_det.START_DATE%TYPE,
                             B_CPO_QTY  net_det.ORD_QTY%TYPE,
                             B_CPO_REF  net_det.REFERENCE%TYPE,
                             B_CPO_REF_LINE net_det.REF_LINE%TYPE,
                             p_wc wc.wc%TYPE DEFAULT g_4_null,p_out VARCHAR2,
                             p_start_time VARCHAR2 DEFAULT g_low_time ); -- PRD 1026

  PROCEDURE comp_due_date(p_start_date net_det.start_date%TYPE,p_lto bom.lto%TYPE,
          p_out_date OUT date, p_out_time OUT VARCHAR2,
          p_start_time VARCHAR2 DEFAULT g_low_time, p_pick_lt itccnadd.mfg_pick_lt%TYPE DEFAULT 0,
          p_pick_in_hrs VARCHAR2 DEFAULT ' '); -- PRD 1026

  PROCEDURE MREXPLU_CF_PROC( P_START_DATE net_det.START_DATE%TYPE,
                             P_CPO_QTY  net_det.ORD_QTY%TYPE,
                             P_CPO_REF  net_det.REFERENCE%TYPE,
                             P_CPO_REF_LINE net_det.REF_LINE%TYPE,
                             p_start_time VARCHAR2 DEFAULT g_low_time); -- PRD 1026
  FUNCTION CHECK_NULL(P_DATE DATE) RETURN BOOLEAN;
  FUNCTION MREXPLU_CALADJ(IN_DATE DATE,IN_QTY NUMBER) RETURN DATE;

  -- for debuging only comment OUT before releasing to dev test
  g_debug_no NUMBER;
  PROCEDURE Msg(p_msg VARCHAR2, p_no NUMBER  DEFAULT -1 );-- PRD 1026
  -- v_msg_no   NUMBER; for debuging only
  -- MRD 835
  TYPE ml_plan_attrib_tabtyp  IS TABLE OF mrenthdr%ROWTYPE INDEX BY BINARY_INTEGER ;
  g_ml_attrib_arr       ml_plan_attrib_tabtyp;
  g_ml_attrib_arr_null  ml_plan_attrib_tabtyp;
  -- PRD 1121
  g_max_cpo_qty         itccnadd.max_cpo_qty%TYPE;
  -- PRD 32517
  g_ml_planning_attributes VARCHAR2(1);
  g_ml_attrib_or_entity    VARCHAR2(1);
  -- PRD 1134
  g_mre_exc               VARCHAR2(1);
  g_component_is_entity   VARCHAR2(1);
  g_create_mre_exc        VARCHAR2(1);

  TYPE reject_seq_typ IS TABLE OF NUMBER INDEX BY net_det.mrp_net_seq%TYPE;

  g_reject_seq_arr      reject_seq_typ;
  g_reject_seq_arr_null reject_seq_typ;
  g_mas_loc_type          VARCHAR2(1);

  function component_is_entity return VARCHAR2
  is
    v_ret VARCHAR2(1) := 'N';
  BEGIN
    BEGIN
      SELECT 'Y' INTO v_ret
      FROM bom, itccnadd itm
      WHERE (bom.ccn = my_ccn)          AND   (bom.bcr_type = 'CUR')
        AND (bom.item = my_item)        AND   (bom.revision = my_revision)
        AND (bom.bcr_alt = ' ')         AND   (itm.ccn = bom.ccn)
        AND (itm.item = bom.comp_item)  AND   (itm.revision = bom.comp_rev)
        AND (bom.comp_qty != 0)         AND   (bom.alt_comp = ' ')
        AND (nvl(itm.planning_by_entity,'N') = 'Y')
        AND (nvl(bom.effbeg, s_visibility)  <= s_visibility)
        AND (nvl(bom.effend, my_as_of_date) >= my_as_of_date)
        AND ROWNUM < 2;
    EXCEPTION
      WHEN no_data_found THEN
      v_ret := 'N';
    END;
    return v_ret;
  END component_is_entity ;

  --- END PRD 1134
  --PRD 1026-2 New functions
  function allocate_sub(  p_sub_item char_array
                          ,p_sub_rev char_array
                          ,p_sub_rec sub_rec_row_typ
                          , p_sub_req_qty NUMBER
                          ,p_net_seq VARCHAR2
                          , p_det_seq in OUT VARCHAR2)
         return NUMBER
  is
    TYPE hdr_row_typ is record (
      hdr_rowid       urowid,
      ent_rowid       urowid,
      demand_qty      net_hdr.mrp_sub_demand_qty%TYPE,
      mov_sup_qty     net_hdr.mrp_sub_demand_qty%TYPE,
      non_mov_sup_qty net_hdr.mrp_sub_demand_qty%TYPE,
      cpo_date        date,
      not_scrap_pct   net_hdr.scrap_pct%TYPE,
      by_entity       VARCHAR2(1));

    TYPE hdr_tab_typ          IS TABLE OF hdr_row_typ     index by binary_integer;
    TYPE rowid_tab_typ        IS TABLE OF UROWID          index by binary_integer;
    TYPE rowid_tab_typ_array  IS TABLE OF rowid_tab_typ   index by binary_integer;
    TYPE qty_array_typ        IS TABLE OF qty_array       index by binary_integer;
    TYPE integer_typ          IS TABLE OF integer         index by binary_integer;
    TYPE char_arr_tab         IS TABLE OF char_array      index by binary_integer;
    v_hdr               hdr_tab_typ;          -- Store net_hdr/mrenthdr data
    v_allocated_qty     qty_array;            -- allocated qty per sub
    v_available_qty     qty_array;            -- Available qty of ITEM(being substituted) of current sub
    v_supply_qty        qty_array_typ;        -- supp qty for each sub_net row
    v_consume_qty       qty_array_typ;        -- consume qty for each sub_net row
    v_net_seq           char_arr_tab ;
    v_rowid             rowid_tab_typ_array ; -- ROWID of sub_net
    v_update_index      integer_typ;          -- upper boundry of sub_net rows used
    v_max_available_qty net_det.ord_qty%TYPE; -- max available qty of ITEM(being substituted)
    v_req_qty           net_det.ord_qty%TYPE; -- Required qty of ITEM(being substituted)
    v_partial           boolean;              -- Indicates that full req qty of ITEM is not available
    PROCEDURE update_proc( i NUMBER) is
    BEGIN
       IF v_hdr(i).by_entity  = 'Y' THEN
        UPDATE net_hdr
          SET mrp_sub_renetting = 'Y', mrp_llc_hdr = p_sub_rec(i).llc
        WHERE ROWID = v_hdr(i).hdr_rowid ;
        UPDATE mrenthdr
          SET mrp_sub_demand_qty = mrp_sub_demand_qty + v_allocated_qty(i)
        WHERE ROWID = v_hdr(i).ent_rowid ;
      ELSE
        UPDATE net_hdr
          SET mrp_sub_demand_qty = mrp_sub_demand_qty + v_allocated_qty(i) ,
                mrp_sub_renetting = 'Y', mrp_llc_hdr = p_sub_rec(i).llc
        WHERE ROWID = v_hdr(i).hdr_rowid ;
      END IF;
      p_det_seq := p_det_seq + 1 ;

      INSERT INTO net_det
             ( CCN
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
               ,ORD_QTY
               ,DUE_ADATE
               ,MOVE_FLAG
               ,ORDER_TYPE
               ,PEGGED
               ,DUE_TIME
               ,REQD_OR_SUB_ITEM
               ,REQD_OR_SUB_REV)
      VALUES ( MY_CCN
               ,MY_MPS_TYPE
               ,MY_CYCLE
               ,'999'
               ,P_SUB_REC(I) .LLC
               ,P_SUB_REC(I) .SUB_ITEM
               ,P_SUB_REC(I) .SUB_REV
               ,NEXT_DET_SEQ
               ,TRUNC(G_SUB_REQ_DATE)
               ,'Q'
               ,'SUB'
               ,'SUB- '||P_NET_SEQ
               ,LPAD(P_DET_SEQ, 6, '0')
               ,DECODE(G_ML_ATTRIB_OR_ENTITY, 'Y', G_MAS_LOC, ' ')
               ,V_ALLOCATED_QTY(I)
               ,-- 02/25/06
                TO_CHAR( TRUNC(G_SUB_REQ_DATE)
               ,'j') - G_PROIV_DATE_OFFSET
               ,' '
               ,'S'
               ,' '
               ,NVL(TO_CHAR(G_SUB_REQ_DATE, 'HH24MISS')
               ,G_LOW_TIME)
               ,MY_ITEM
               ,MY_REVISION) ;

      INSERT INTO MRSUBDET
             (CCN
             ,MPS_TYPE
             ,MRP_CYCLE_ID
             ,MRP_LLC_HDR
             ,MRP_LLC
             ,ITEM
             ,REVISION
             ,MRP_NET_SEQ
             ,MRSUBDET_SEQ
             ,SUB_ITEM
             ,SUB_REVISION
             ,SUB_CONSUME_QTY)
      VALUES ( MY_CCN
             ,MY_MPS_TYPE
             ,MY_CYCLE
             ,'999'
             ,MY_LLC
             ,MY_ITEM
             ,MY_REVISION
             ,P_NET_SEQ
             ,LPAD(P_DET_SEQ, 10, 0)
             ,P_SUB_REC(I) .SUB_ITEM
             ,P_SUB_REC(I) .SUB_REV
             ,V_ALLOCATED_QTY(I) ) ;

    IF v_consume_qty(i).count > 0 THEN
      forall j in 1..v_update_index(i)
        UPDATE sub_net SET consume_qty = v_consume_qty(i)(j)
            WHERE  ccn = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle
            AND item = p_sub_item(i) AND revision = p_sub_rev(j)
            AND mrp_net_seq = v_net_seq(i)(j);
      END IF;
      null;
    END update_proc;

    function check_avail(i NUMBER, p_req_qty NUMBER, p_count integer DEFAULT 1) return boolean is
      v_max_qty NUMBER;
      v_mov_qty NUMBER;
      v_req_qty NUMBER := p_req_qty;
    BEGIN
      v_allocated_qty(i) := 0 ;
      v_max_qty := (v_hdr(i).mov_sup_qty + v_hdr(i).non_mov_sup_qty
            - v_hdr(i).demand_qty);
      IF v_max_qty <= 0 THEN
        return false;
      END IF;
      v_mov_qty := greatest((v_hdr(i).mov_sup_qty
            - v_hdr(i).demand_qty),0);
      IF v_mov_qty > v_req_qty THEN
        v_allocated_qty(i) := v_req_qty;
      ELSE
        v_allocated_qty(i) := v_mov_qty;
      END IF;
      v_req_qty := v_req_qty - v_allocated_qty(i);
      IF v_req_qty > 0 AND v_consume_qty(i).count > 0 THEN
        for j in v_consume_qty(i).first..v_consume_qty(i).last
        loop
          v_update_index(i) := j;
          IF v_supply_qty(i)(j) > v_req_qty THEN
            v_allocated_qty(i) := v_allocated_qty(i) + v_req_qty;
            v_consume_qty(i)(j) := v_req_qty;
            v_req_qty := 0 ;
            exit;
          ELSE
            v_allocated_qty(i) := v_allocated_qty(i) + v_supply_qty(i)(j);
            v_req_qty :=  v_req_qty - v_supply_qty(i)(j);
            v_consume_qty(i)(j) := v_supply_qty(i)(j) ;
          END IF;
        END loop;
      END IF;
      IF p_count = 1 THEN
        update_proc(i);
      END IF;
      return true;
    END check_avail;
    BEGIN
      IF p_sub_rec.count = 0 THEN
        return 0 ;
      END IF;
      for i in p_sub_rec.first..p_sub_rec.last
      loop
      BEGIN
        SELECT a.ROWID, a.ROWID, a.mrp_sub_demand_qty, a.mrp_sub_mov_sup_qty, a.mrp_sub_non_mov_sup_qty,
              a.mrp_sub_last_cpo_date, (1 - round(nvl(scrap_pct,0) / 100,4)),nvl(planning_by_entity, ' ')
        INTO v_hdr(i)
        FROM net_hdr a
        WHERE a.ccn = my_ccn AND a.mps_type = my_mps_type AND a.mrp_cycle_id = my_cycle
          AND (( a.mrp_llc_hdr = '999') or (a.mrp_llc_hdr = p_sub_rec(i).llc))
          AND a.item = p_sub_rec(i).sub_item  AND a.revision = p_sub_rec(i).sub_rev
          AND not (a.item = my_item AND a.revision = my_revision)
        for UPDATE ;
        IF v_hdr(i).by_entity  = 'Y' THEN
            SELECT v_hdr(i).hdr_rowid, a.ROWID, a.MRP_SUB_DEMAND_QTY, a.MRP_SUB_mov_sup_QTY, a.MRP_SUB_non_mov_sup_QTY,
              a.mrp_sub_last_cpo_date, (1 - round(scrap_pct / 100,4)),v_hdr(i).by_entity
            INTO v_hdr(i)
            FROM mrenthdr a
            WHERE a.ccn = my_ccn AND a.mps_type = my_mps_type AND a.mrp_cycle_id = my_cycle
              AND (( a.mrp_llc_hdr = '999') or (a.mrp_llc_hdr = p_sub_rec(i).llc))
              AND a.item = p_sub_rec(i).sub_item  AND a.revision = p_sub_rec(i).sub_rev AND mas_loc = g_mas_loc
              AND not (a.item = my_item AND a.revision = my_revision)
            for UPDATE ;
        END IF;
        msg('FROM net_hdr got:dem qty:'||v_hdr(i).demand_qty||':sub item:'||p_sub_rec(i).sub_item,1005);
         EXCEPTION
        WHEN no_data_found THEN
          return 0 ;
      END;
      BEGIN
        SELECT mrp_net_seq, supply_qty - nvl(consume_qty,0), nvl(consume_qty,0)
        bulk collect INTO v_net_seq(i), v_supply_qty(i), v_consume_qty(i)
        FROM sub_net
        WHERE  ccn = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle
          AND item = p_sub_rec(i).sub_item AND revision = p_sub_rec(i).sub_rev
          AND due_date  between v_hdr(i).cpo_date AND g_sub_req_date
          AND supply_qty - nvl(consume_qty,0) > 0
          order by due_date desc;
      EXCEPTION
        WHEN no_data_found THEN
          null;
      END;
      END loop;
      v_max_available_qty := p_sub_req_qty;
      v_partial := false;
      for i in p_sub_rec.first..p_sub_rec.last
      loop
        IF v_partial THEN
          v_req_qty := v_max_available_qty * p_sub_rec(i).qty_mult;
        ELSE
          v_req_qty := p_sub_req_qty * p_sub_rec(i).qty_mult;
        END IF;
        IF not check_avail(i, round((v_req_qty/v_hdr(i).not_scrap_pct),4), p_sub_rec.count) THEN
          IF not check_avail(i, v_req_qty, p_sub_rec.count) THEN
            return 0 ;
          END IF;
        END IF;
        v_available_qty(i) :=  round((v_allocated_qty(i) * v_hdr(i).not_scrap_pct)/p_sub_rec(i).qty_mult,4);
        IF v_max_available_qty > v_available_qty(i) THEN
          v_max_available_qty := v_available_qty(i);
          v_partial := true;
        END IF;
      END loop;
      IF p_sub_rec.count > 1 THEN
        for i in p_sub_rec.first..p_sub_rec.last
        loop
          IF v_max_available_qty = v_available_qty(i) THEN
            update_proc(i);
          ELSE
            IF not check_avail(i, round(((v_max_available_qty * p_sub_rec(i).qty_mult)/v_hdr(i).not_scrap_pct),4)) THEN
              raise_application_error(-20031 , 'Coding error');
            END IF;
          END IF;
        END loop;
    END IF;
    return nvl(v_max_available_qty,0);
  END allocate_sub;

  function net_sub(p_req_qty net_det.ord_qty%TYPE, p_exclusion_grp VARCHAR2, p_dir VARCHAR2,
      p_bom_useq VARCHAR2, p_customer VARCHAR2, p_cus_buy_loc VARCHAR2,
      p_parent_item VARCHAR2, p_parent_revision VARCHAR2, p_ref_seq VARCHAR2 , p_source VARCHAR2,
      p_exception_grp  VARCHAR2  )
      return net_det.ord_qty%TYPE is
    pragma autonomous_transaction;
    --v_req_qty       net_det.ord_qty%TYPE;
    v_alloc_qty     net_det.ord_qty%TYPE := 0 ;
    v_sub_array     sub_rec_row_typ;
    v_sub_rec_null  sub_rec_row_typ;
    v_sub_param     sub_rec_row_typ;
    v_sub_item      char_array;
    v_sub_rev       char_array;
    v_index         integer;
    k               integer;
    v_net_seq       net_det.mrp_net_seq%TYPE := next_det_seq;
    v_det_seq       integer := 0 ;
  BEGIN
     IF nvl(p_exception_grp,' ') = ' ' THEN  -- non EXCEPTION substitutes
        SELECT sub_option,sub_item,sub_rev,a.qty_mult, decode(b.cost_method,'CON',' ',LPAD(TO_CHAR(b.LLC),3,0))
        bulk collect INTO v_sub_array
        FROM item_sub a, item_ccn b
        WHERE a.ccn = my_ccn AND a.ccn = b.ccn AND a.item = my_item AND a.sub_item = b.item
          AND a.revision = my_revision  AND a.sub_rev = b.revision
          AND ( ( p_source != 'O') OR
                (( p_source = 'O' AND nvl(a.sub_option,' ') = ' ' AND a.qty_mult = 1 )))
          AND nvl(a.halt,' ') != 'Y'
          AND (( nvl(p_exclusion_grp,' ') = ' ')  OR
               ( nvl(p_exclusion_grp,' ') != ' ') AND not exists
                  ( SELECT 'Y' FROM egsubxcl x
                    WHERE x.ccn = a.ccn AND x.sub_item = a.sub_item AND x.sub_rev = a.sub_rev
                    AND x.sub_excl_grp = p_exclusion_grp ))
        order by to_number(decode(p_dir,'Y',nvl(trim(a.priority),0),
            ' ',(nvl(trim(a.priority),0) * (-1)))) asc;
   ELSE --  for EXCEPTION group
        SELECT sub_option,sub_item,sub_rev,e.qty, decode(i.cost_method,'CON',' ',LPAD(TO_CHAR(i.LLC),3,0))
        bulk collect INTO v_sub_array
        FROM egsbexc e, item_ccn i
        WHERE e.ccn = my_ccn          AND e.sub_exc_grp = p_exception_grp
          AND e.item = p_parent_item  AND e.revision    = p_parent_revision
          AND e.comp_item = my_item   AND e.comp_rev    = my_revision
          -- AND e.egsbexc_seq = p_ref_seq 03/14
          AND ( ( p_source != 'O') OR
                (( p_source = 'O' AND nvl(e.sub_option,' ') = ' ' )))
          AND nvl(e.halt,' ') != 'Y'
          AND e.ccn = i.ccn AND e.sub_item = i.item AND e.sub_rev = i.revision
        order by to_number(decode(p_dir,'Y',nvl(trim(e.priority),0),
            ' ',(nvl(trim(e.priority),0) * (-1)))) asc;
    END IF;
    msg('Rows found:'||v_sub_array.count||':TYPE:'||p_exception_grp||':',1005);
    IF v_sub_array.count = 0 THEN
      rollback;
      return 0 ;
    END IF;
    v_index := v_sub_array.first;
    while v_alloc_qty < p_req_qty AND v_index <= v_sub_array.last
    loop
      v_sub_param := v_sub_rec_null;
      v_sub_param(1) := v_sub_array(v_index);
      v_sub_item(1)  := v_sub_param(1).sub_item;
      v_sub_rev(1)   := v_sub_param(1).sub_rev;
      v_index := v_index + 1;
      IF p_source != 'O' THEN -- validate logic
        k := 1;
        while  (v_index )  <= v_sub_array.last
        loop
            IF v_sub_param(k).sub_option = v_sub_array(v_index ).sub_option
              AND v_sub_param(k).sub_option != ' ' THEN
            v_sub_param(k+1) := v_sub_array(v_index );
            v_sub_item(k+1)  := v_sub_param(k+1).sub_item;
            v_sub_rev(k+1)   := v_sub_param(K+1).sub_rev;
            v_index := v_index + 1;
            k := k + 1;
          ELSE
            exit;
          END IF;
        END loop;
      END IF;
      v_alloc_qty := v_alloc_qty +
        allocate_sub(v_sub_item, v_sub_rev, v_sub_param, p_req_qty - v_alloc_qty,v_net_seq,v_det_seq);
    END loop;
     msg('Alloc qty:'||v_alloc_qty||':sub item:'||v_sub_item(1)||':',1005);
    IF v_alloc_qty > 0 THEN
      insert INTO net_det(
         ccn,mps_type,mrp_cycle_id, mrp_llc_hdr, mrp_llc,item,revision,mrp_net_seq,
         due_date,pqx,source,reference,ref_line, mas_loc, ord_qty,
         due_adate, move_flag, order_type, pegged,
         due_time,reqd_or_sub_item,reqd_or_sub_rev)
      values (
          my_ccn,my_mps_type,my_cycle,'999',my_llc,my_item,my_revision,v_net_seq,
          trunc(g_sub_req_date), 'P','SUB','SUB- '||p_ref_seq,lpad('1',6,'0'),
          decode(g_ml_attrib_or_entity,'Y',g_mas_loc,' '),v_alloc_qty,-- 02/25/06
          to_char( trunc(g_sub_req_date),'j') - g_proiv_date_offset ,' ', 'S',' ',
          nvl(to_char(g_sub_req_date,'HH24MISS'),g_low_time),'Details in MRSUBDET Table', ' ');
        commit;
    ELSE
      rollback;
    END IF;
    return v_alloc_qty;
  END net_sub;
  PROCEDURE delete_orphan(p_seq integer) is
    TYPE item_arr_typ IS TABLE OF net_det.item%TYPE;
    TYPE rev_arr_typ IS TABLE OF net_det.revision%TYPE;
    TYPE llc_arr_typ IS TABLE OF net_det.mrp_llc%TYPE;
    v_item_array item_arr_typ;
    v_rev_array  item_arr_typ;
    v_llc_array  item_arr_typ;
  BEGIN
    delete net_hdr
    WHERE (ccn = my_ccn) AND (mps_type = my_mps_type) AND (mrp_cycle_id = my_cycle)
      AND (mrp_llc_hdr != '999' ) AND (mrp_jitm_proc_seq = p_seq )
    returning mrp_llc, item, revision bulk collect
    INTO v_llc_array, v_item_array, v_rev_array;
    forall i in v_item_array.first..v_item_array.last
      DELETE net_det
      WHERE ccn = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle
      AND mrp_llc_hdr = '999'  AND mrp_llc = v_llc_array(i)
      AND item = v_item_array(i) AND revision = v_rev_array(i);
    forall i in v_item_array.first..v_item_array.last
      DELETE mrenthdr
      WHERE ccn = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle
      AND mrp_llc_hdr = '999'
      AND item = v_item_array(i) AND revision = v_rev_array(i);
    commit;
 END delete_orphan;
-- PRD 1026
PROCEDURE Msg(p_msg VARCHAR2, p_no NUMBER  DEFAULT -1 ) IS
PRAGMA autonomous_transaction;
BEGIN
   IF p_no = g_debug_no THEN -- debug on
   --IF p_no = -1 THEN           -- debug off
   NULL;
      dbms_output.put_line(p_msg);
--        Jm_Debug(p_msg);
   END IF;
   --insert INTO jsc_msg values ( jsc_seq.nextval,p_msg);
   COMMIT;
END Msg;
--MRD 835
/**********************************************************************************************

***********************************************************************************************/
PROCEDURE use_ml_attributes(p_index INTEGER) IS
BEGIN
      my_plan_fence_date :=  TO_DATE(1,'j');
      my_dem_fence  := TO_DATE(1,'j');
      IF my_module = 'MPS' THEN
         IF g_ml_attrib_arr(p_index).planfence != 0 THEN
            my_plan_fence_date := my_as_of_date + g_ml_attrib_arr(p_index).planfence;
            my_hdr_last_seq := ( 0 - 1);
         END IF;
         my_dem_fence := my_as_of_date + g_ml_attrib_arr(p_index).demfence + 1;
      END IF;
      /* ************ SET global variables ******** */
      s_not_scrap_pct := 1 - ROUND(g_ml_attrib_arr(p_index).scrap_pct / 100,4);
     -- 20485soln restore these values FROM g_ml_attrib_arr
      my_dts_lt_in_hrs          :=g_ml_attrib_arr(p_index).dts_lt_in_hrs;
      my_fix_lt_in_hrs          :=g_ml_attrib_arr(p_index).fix_lt_in_hrs;
      my_prep_lt_in_hrs         :=g_ml_attrib_arr(p_index).prep_lt_in_hrs;
      my_req_lt_in_hrs          :=g_ml_attrib_arr(p_index).req_lt_in_hrs;
      my_safe_lt_in_hrs         :=g_ml_attrib_arr(p_index).safe_lt_in_hrs;
      my_var_lt_in_hrs          :=g_ml_attrib_arr(p_index).var_lt_in_hrs;
      my_mfg_pick_lt            :=g_ml_attrib_arr(p_index).mfg_pick_lt;
      my_mfg_pick_lt_in_hrs     :=g_ml_attrib_arr(p_index).mfg_pick_lt_in_hrs;
-- END 20485soln
      my_dts_lt_hrs  := 0;
      my_dts_lt_days := 0;
      IF my_dts_lt_in_hrs = 'Y' THEN
         my_dts_lt_hrs  :=  g_ml_attrib_arr(p_index).dts_lt;
      ELSE
         my_dts_lt_days :=  g_ml_attrib_arr(p_index).dts_lt;
      END IF;
      IF my_safe_lt_in_hrs = 'Y' THEN
         my_dts_lt_hrs  :=  my_dts_lt_hrs + g_ml_attrib_arr(p_index).safe_lt;
      ELSE
         my_dts_lt_days :=  my_dts_lt_days + g_ml_attrib_arr(p_index).safe_lt;
      END IF;
      IF my_pull_lt_in_hrs = 'Y' THEN
         my_dts_lt_hrs  :=  my_dts_lt_hrs + g_ml_attrib_arr(p_index).pull_lt;
      ELSE
         my_dts_lt_days :=  my_dts_lt_days + g_ml_attrib_arr(p_index).pull_lt;
      END IF;

      my_sub_lt_hrs  := 0;
      my_sub_lt_days := 0;
      IF my_prep_lt_in_hrs = 'Y' THEN
         my_sub_lt_hrs  :=  g_ml_attrib_arr(p_index).prep_lt;
      ELSE
         my_sub_lt_days :=  g_ml_attrib_arr(p_index).prep_lt;
      END IF;
      IF my_req_lt_in_hrs = 'Y' THEN
         my_sub_lt_hrs  :=  my_sub_lt_hrs + g_ml_attrib_arr(p_index).req_lt;
      ELSE
         my_sub_lt_days :=  my_sub_lt_days + g_ml_attrib_arr(p_index).req_lt;
      END IF;
      /*my_dts_lt := g_ml_attrib_arr(p_index).dts_lt + g_ml_attrib_arr(p_index).safe_lt +
            g_ml_attrib_arr(p_index).pull_lt;
      my_sub_lt := g_ml_attrib_arr(p_index).prep_lt + g_ml_attrib_arr(p_index).req_lt ;*/
      -- PRD 1026 END
      my_phantom := g_ml_attrib_arr(p_index).phantom;
      my_delpol_days := g_ml_attrib_arr(p_index).delpol_days;
      my_ord_qty_mult := g_ml_attrib_arr(p_index).ord_qty_mult;
      my_make := g_ml_attrib_arr(p_index).make;
      my_fix_lt := g_ml_attrib_arr(p_index).fix_lt;
      my_var_lt := g_ml_attrib_arr(p_index).var_lt;
      my_item_cpo_type := g_ml_attrib_arr(p_index).cpo_auto_conv_type;
      my_ordpol_days := g_ml_attrib_arr(p_index).ordpol_days;
      /* ********* SET rsin AND rsout days for the item ********** */
      -- PRD 1026
      s_rsin_days := 0;
      s_rsout_days := 0;
      v_rsin_in_hrs := ' ';
      v_rsout_in_hrs := ' ';
      BEGIN
         IF g_ml_attrib_arr(p_index).abc != ' ' THEN
            SELECT rs_in,rs_out INTO s_rsin_days,s_rsout_days
            FROM abc
            WHERE (ccn = my_ccn) AND (abc = g_ml_attrib_arr(p_index).abc);
         END IF;
      EXCEPTION
         WHEN NO_DATA_FOUND THEN NULL;
      END;
      g_ml_maxstk := g_ml_attrib_arr(p_index).maxstock;
      g_ent_maxstk:= g_ml_attrib_arr(p_index).entity_max_stock;
      --IF g_by_entity = 'Y' THEN
      IF g_ml_attrib_or_entity = 'Y' THEN --PRD 32517
          my_ord_qty_mult := g_ml_attrib_arr(p_index).ord_qty_mult ;
          my_order_qty    := g_ml_attrib_arr(p_index).ord_qty ;  -- 16217soln
          g_max_cpo_qty   := g_ml_attrib_arr(p_index).max_cpo_qty ;--PRD 1121
      ELSE
          my_ord_qty_mult := g_ml_attrib_arr(0).ord_qty_mult;
          my_order_qty    := g_ml_attrib_arr(0).ord_qty ;  -- 16217soln
          g_max_cpo_qty   := g_ml_attrib_arr(0).max_cpo_qty ; --PRD 1121
      END IF;
      my_spare            := g_ml_attrib_arr(p_index).spare ; --PRD 32517
END use_ml_attributes;
/**********************************************************************************************

***********************************************************************************************/
PROCEDURE MREXPLU_MAIN(P_CCN            net_hdr.CCN%TYPE,
                       P_MPS_TYPE       net_hdr.MPS_TYPE%TYPE,
                       P_CYCLE          net_hdr.MRP_CYCLE_ID%TYPE,
                       P_BASE_DAY       VARCHAR2,
                       P_TOT_PROC       NUMBER,
                       P_PROC_SEQ       NUMBER ,
                       P_ROWID          ROWID ) IS
BEGIN
  --JSC
  MY_PROC_SEQ       := P_PROC_SEQ ;
  MY_TOT_PROC       :=   P_TOT_PROC ;
  G_JOB_ROWID       := P_ROWID ;
  -- MY_TERM        :=  USERENV('SESSIONID') ;
    my_term         :=  next_session_id;
  MY_CCN            := P_CCN;
  MY_MPS_TYPE       := P_MPS_TYPE;
  MY_CYCLE          := P_CYCLE;
  MY_BASE_DAY       := Glovia_To_Number(P_BASE_DAY);
  MY_ITEM           := ' ';
  MY_REVISION       := ' ';
  MY_HDR_ROW_COUNT  := 0;

  BEGIN

    UPDATE mrp_job
      SET  NETTING_START_DATE = SYSDATE
          ,NETTING_START_TIME =  TO_CHAR(SYSDATE, G_TIME_FMT )
      WHERE ROWID = G_JOB_ROWID ;

    SELECT MAX_LLC
      INTO MY_MAX_LLC
      FROM mrp_job
     WHERE ROWID = G_JOB_ROWID;

  EXCEPTION
    WHEN OTHERS THEN
      Smp_Package.EXCEPTION_PROCEDURE(Glovia.proc_crash );
  END  ;

  IF MY_MPS_TYPE = ' ' THEN
    MY_MODULE     := 'MRP';
    MY_WRKD_TYPE  := 'CUR';
  ELSE
    MY_MODULE     := 'MPS';
    MY_WRKD_TYPE  := MY_MPS_TYPE;
  END IF;

  /* ************ READ CYCLE ********* */
  g_low_date := TO_DATE(my_base_day + g_proiv_date_offset,'j');    --20326soln
  SELECT  AS_OF_DATE
        ,(AS_OF_DATE + PLAN_HOR - 1)
        , MPS_FORECAST_DEMAND
        ,REV_TIME
        ,
        --   (RESCH_OUT_FIRM + AS_OF_DATE), RESCH_OUT_EXC,RESCH_IN_EXC, CANCEL_EXC, PLAN_EXC, OVSTK_EXC,
        decode(resch_out_firm,0,g_low_date,(RESCH_OUT_FIRM + AS_OF_DATE))
        , RESCH_OUT_EXC
        ,RESCH_IN_EXC
        , CANCEL_EXC
        , PLAN_EXC
        , OVSTK_EXC
        ,NVL(past_due_exc,' ')
        , NVL(past_due_days,0)
        ,NVL(supp_resc_aps_sync,g_4_null)
        ,nvl(ml_planning_attributes,g_4_null) -- PRD 32517
        ,nvl(mre_exc,g_4_null) -- PRD 1134
        ,plan_at_hour
        , cyc_net_substitute  --PRD 1026
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
        ,cyc_user_alpha1
        -- 2009/10/22 CR)TAKEUCHI ADD - END
        -- 2010/06/15 CR)TAKEUCHI ADD - SATRT
        ,NVL(RTRIM(cyc_user_alpha3),' ')
        -- 2010/06/15 CR)TAKEUCHI ADD - END
    INTO MY_AS_OF_DATE
        ,S_VISIBILITY
        ,MY_FOR_DEM
        ,MY_REV_TIME
        ,S_RSOUT_FIRM_PER_DATE
        ,MY_RESCH_OUT_EXC
        ,MY_RESCH_IN_EXC
        ,MY_CANCEL_EXC
        ,MY_PLAN_EXC
        ,MY_OVER_EXC
        ,gv_past_due_exc
        , gv_past_due_days
        ,g_supp_resc_aps_sync
        ,g_ml_planning_attributes
        ,g_mre_exc --PRD 1134
        ,g_plan_at_hour
        ,g_cyc_substitute --PRD 1026
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
        ,g_budget_group
        -- 2009/10/22 CR)TAKEUCHI ADD - END
        -- 2010/06/15 CR)TAKEUCHI ADD - SATRT
        ,g_defa_wc
        -- 2010/06/15 CR)TAKEUCHI ADD - END
  FROM mrp_cyc
  WHERE (CCN = MY_CCN)
    AND (MPS_TYPE = MY_MPS_TYPE)
    AND (MRP_CYCLE_ID = MY_CYCLE);

  MY_REVIEW_DATE := MY_AS_OF_DATE + MY_REV_TIME;

  IF (MY_RESCH_OUT_EXC = 'Y') OR (MY_RESCH_IN_EXC = 'Y') OR (MY_CANCEL_EXC = 'Y') THEN
    S_RS_CAN_MSGS := 'Y';
  ELSE
    S_RS_CAN_MSGS := ' ';
  END IF;

  -- g_low_date := TO_DATE(my_base_day + g_proiv_date_offset,'j');  20326soln
  -- MRd 772 for intialisating arrays used in net_det_proc
  FOR ini IN 1..g_queue_size LOOP
    g_null_qty_arr(ini) := 0 ;
    g_base_date_arr(ini):= g_low_date;
    g_null_char_arr(ini):= g_4_null;
  END LOOP;

  -- jni 02/19/2001 - mrd 257
  IF gv_past_due_exc = 'Y' THEN
    gv_past_due_date := GREATEST((my_as_of_date - gv_past_due_days),g_low_date);
  END IF;

  -- PRD 1026
  g_renetting := ' ';

  net_hdr_proc;

  IF g_cyc_substitute = 'Y' THEN
    g_renetting := 'Y';
    net_hdr_proc;
    delete_orphan(p_proc_seq);
  END IF;

  --NET_HDR_PROC;
  -- END PRD 1026

  /*
  UPDATE mrp_cyc SET this UPDATE is being done in net_hdr_proc
  EXP_DATE = SYSDATE,
  EXP_TIME = TO_CHAR(SYSDATE,'HH24MISS')
  WHERE
  (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND
  (MRP_CYCLE_ID = MY_CYCLE);
  COMMIT;
  */

EXCEPTION
   WHEN OTHERS THEN
      Smp_Package.CRASHED(G_JOB_ROWID, SQLERRM, MY_ITEM, MY_REVISION , MY_HDR_ROW_COUNT );-- abnormal exit
END MREXPLU_MAIN;
/*
********************************************
    READ ITEMS FROM net_hdr
********************************************
*/
PROCEDURE NET_HDR_PROC
IS
  CURSOR NET_HDR_CUR
  IS
    SELECT PLANFENCE
          ,DEMFENCE
          ,SCRAP_PCT
          ,DTS_LT
          ,SAFE_LT
          ,PULL_LT
          ,PREP_LT
          ,REQ_LT
          ,COST_METHOD
          ,PHANTOM
          ,SPARE
          ,MRP_DELPOL_DAYS
          ,MRP_DATA_FOR_PROJ_PO
          ,ORD_QTY
          ,NVL(ORD_QTY_MULT, 1) ORD_QTY_MULT
          ,MAKE
          ,FIX_LT
          ,VAR_LT
          ,MRP_LLC
          ,ITEM
          ,REVISION
          ,MRP_LAST_EXC_SEQ
          ,CPO_AUTO_CONV_TYPE
          ,MRP_ORDPOL_DAYS
          ,ABC
          ,MRP_LLC_HDR
          ,MRP_BEG_NET_AVAIL_QTY
          ,MAXSTOCK
          ,MAT_SUPPLY
          ,ROWID
          ,PLANNING_BY_ENTITY
          ,ENTITY_MAX_STOCK
          ,NVL(ISSUE_QTY_MULTIPLE, 1) ISSUE_QTY_MULTIPLE
          ,DECODE(NVL(MAX_CPO_QTY, 0)
          ,0
          ,G_HIGH_QTY
          ,MAX_CPO_QTY) MAX_CPO_QTY --PRD 1121
          ,DTS_LT_IN_HRS
          ,FIX_LT_IN_HRS
          ,PREP_LT_IN_HRS
          ,PULL_LT_IN_HRS
          ,REQ_LT_IN_HRS --PRD 1026
          ,SAFE_LT_IN_HRS
          ,VAR_LT_IN_HRS
          ,NVL(MFG_PICK_LT, 0) MFG_PICK_LT
          ,NVL(MFG_PICK_LT_IN_HRS, ' ') MFG_PICK_LT_IN_HRS
      FROM net_hdr
     WHERE (CCN = MY_CCN)
       AND (MPS_TYPE = MY_MPS_TYPE)
       AND (MRP_CYCLE_ID = MY_CYCLE)
       AND (MRP_LLC_HDR = MY_LLC)
       AND (MRP_JITM_PROC_SEQ = MY_PROC_SEQ)
     ORDER BY ITEM
             ,REVISION;

  S_OVER_QTY   net_hdr.MRP_OVERSTOCK_QTY%TYPE;
  -- MRD 835
  CURSOR mrent_cur(p_item VARCHAR2, p_revision VARCHAR2)
  IS
    SELECT *
      FROM MRENTHDR A
     WHERE (A.CCN = MY_CCN)
       AND (A.MPS_TYPE = MY_MPS_TYPE)
       AND (A.MRP_CYCLE_ID = MY_CYCLE)
       AND (A.MRP_LLC_HDR = '999')
       AND (A.ITEM = P_ITEM)
       AND (A.REVISION = P_REVISION)
     ORDER BY A.MAS_LOC_TYPE
             ,A.MAS_LOC ;
    k INTEGER;
BEGIN
  MY_LLC := PROIV_NULL ;
  MY_HDR_ROW_COUNT := 0 ;
  WHILE MY_LLC != '999'

  LOOP
    FOR HDR IN NET_HDR_CUR LOOP

      COMMIT;

      --PRD 1026
      -- 20485soln store these values in g_ml_attrib_arr(0) also some redundancy here
      my_dts_lt_in_hrs          :=hdr.dts_lt_in_hrs;
      my_fix_lt_in_hrs          :=hdr.fix_lt_in_hrs;
      my_prep_lt_in_hrs         :=hdr.prep_lt_in_hrs;
      my_pull_lt_in_hrs         :=hdr.pull_lt_in_hrs;
      my_req_lt_in_hrs          :=hdr.req_lt_in_hrs;
      my_safe_lt_in_hrs         :=hdr.safe_lt_in_hrs;
      my_var_lt_in_hrs          :=hdr.var_lt_in_hrs;
      my_mfg_pick_lt            :=hdr.mfg_pick_lt;
      my_mfg_pick_lt_in_hrs     :=hdr.mfg_pick_lt_in_hrs;
      -- MRD 835-- because scope of hdr is only within the loop so this code can't be moved to another PROCEDURE
      g_ml_attrib_arr                 := g_ml_attrib_arr_null ;
      g_ml_attrib_arr(0).abc          := hdr.abc;
      g_ml_attrib_arr(0).demfence     := hdr.demfence;
      g_ml_attrib_arr(0).dts_lt       := hdr.dts_lt;
      g_ml_attrib_arr(0).fix_lt       := hdr.fix_lt;
      g_ml_attrib_arr(0).make         := hdr.make;
      g_ml_attrib_arr(0).maxstock     := hdr.maxstock;
      g_ml_attrib_arr(0).ord_qty      := hdr.ord_qty;
      g_ml_attrib_arr(0).ord_qty_mult := hdr.ord_qty_mult;
      g_ml_attrib_arr(0).phantom      := hdr.phantom;
      g_ml_attrib_arr(0).planfence    := hdr.planfence;
      g_ml_attrib_arr(0).prep_lt      := hdr.prep_lt;
      g_ml_attrib_arr(0).pull_lt      := hdr.pull_lt;
      g_ml_attrib_arr(0).req_lt       := hdr.req_lt;
      g_ml_attrib_arr(0).safe_lt      := hdr.safe_lt;
      g_ml_attrib_arr(0).scrap_pct    := hdr.scrap_pct;
      g_ml_attrib_arr(0).var_lt       := hdr.var_lt;
      g_ml_attrib_arr(0).cpo_auto_conv_type   := hdr.cpo_auto_conv_type;
      g_ml_attrib_arr(0).delpol_days  := hdr.mrp_delpol_days; -- bug fixed 02/06
      g_ml_attrib_arr(0).ordpol_days  := hdr.mrp_ordpol_days;
      g_ml_attrib_arr(0).max_cpo_qty  := hdr.max_cpo_qty; --PRD 1121
      g_ml_attrib_arr(0).spare         := hdr.spare; --PRD 32517
      -- PRD 32517
       -- 20485soln store in array(0)
      g_ml_attrib_arr(0).dts_lt_in_hrs          :=hdr.dts_lt_in_hrs;
      g_ml_attrib_arr(0).fix_lt_in_hrs          :=hdr.fix_lt_in_hrs;
      g_ml_attrib_arr(0).prep_lt_in_hrs         :=hdr.prep_lt_in_hrs;
      g_ml_attrib_arr(0).req_lt_in_hrs          :=hdr.req_lt_in_hrs;
      g_ml_attrib_arr(0).safe_lt_in_hrs         :=hdr.safe_lt_in_hrs;
      g_ml_attrib_arr(0).var_lt_in_hrs          :=hdr.var_lt_in_hrs;
      -- END 20485soln
      g_by_entity := hdr.planning_by_entity ; -- shifted here

      IF g_by_entity = 'Y' or g_ml_planning_attributes = 'Y' THEN
        g_ml_attrib_or_entity := 'Y';
      ELSE
        g_ml_attrib_or_entity := ' ';
      END IF;

      --IF hdr.planning_by_entity = 'Y' THEN
      IF g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
        k := g_ml_attrib_arr.last + 1 ;
        FOR cur IN mrent_cur(hdr.item, hdr.revision) LOOP

          SELECT DECODE(NVL(cur.max_cpo_qty,0),0,g_high_qty,cur.max_cpo_qty)
          INTO cur.max_cpo_qty
          FROM dual; --PRD 1121

          g_ml_attrib_arr(k) := cur; -- values already stored in array -- 20485soln
          k := k+1;
        END LOOP;
      END IF;

      --- END MRD 835
      MY_HDR_ROW_COUNT  := MY_HDR_ROW_COUNT + 1;
      MY_HDR_LAST_SEQ   := 0;

      /* Moved to use_ml_attributes
      MY_PLAN_FENCE_DATE  :=  TO_DATE(1,'j');
      MY_DEM_FENCE        := TO_DATE(1,'j');

      IF MY_MODULE = 'MPS' THEN
        IF HDR.PLANFENCE != 0 THEN
          MY_PLAN_FENCE_DATE := MY_AS_OF_DATE + HDR.PLANFENCE;
          MY_HDR_LAST_SEQ := ( 0 - 1);
        END IF;
        MY_DEM_FENCE := MY_AS_OF_DATE + HDR.DEMFENCE + 1;
      END IF;
      S_NOT_SCRAP_PCT := 1 - ROUND(HDR.SCRAP_PCT / 100,4);
      MY_DTS_LT := HDR.DTS_LT + HDR.SAFE_LT + HDR.PULL_LT;
      MY_SUB_LT := HDR.PREP_LT + HDR.REQ_LT ;
      */

      S_PLAN_HOR_NET_AVAIL := 0;
      MY_COST_METHOD := HDR.COST_METHOD;
      --MY_PHANTOM := HDR.PHANTOM;
      --MY_SPARE := HDR.SPARE; PRD 32517
      --MY_DELPOL_DAYS := HDR.MRP_DELPOL_DAYS;
      MY_DATA_FOR_PO := HDR.MRP_DATA_FOR_PROJ_PO;
      --MY_ORDER_QTY   := HDR.ORD_QTY;  16217soln
      --MY_ORD_QTY_MULT := HDR.ORD_QTY_MULT;
      --MY_MAKE := HDR.MAKE;
      MY_MAT_SUPPLY := HDR.MAT_SUPPLY;
      --MY_FIX_LT := HDR.FIX_LT;
      --MY_VAR_LT := HDR.VAR_LT;
      MY_ITEM := HDR.ITEM;
      MY_REVISION := HDR.REVISION;
      MY_LAST_EXC_SEQ := 0 ; --JSC
      --MY_ITEM_CPO_TYPE := HDR.CPO_AUTO_CONV_TYPE;
      --MY_ORDPOL_DAYS := HDR.MRP_ORDPOL_DAYS;
      /* ********* SET RSIN AND RSOUT DAYS FOR THE ITEM ********** */
      /*
      S_RSIN_DAYS := 0;
      S_RSOUT_DAYS := 0;
      BEGIN
         IF HDR.ABC != ' ' THEN
            SELECT RS_IN,RS_OUT INTO S_RSIN_DAYS,S_RSOUT_DAYS
            FROM ABC
            WHERE (CCN = MY_CCN) AND (ABC = HDR.ABC);
         END IF;
      EXCEPTION
         WHEN NO_DATA_FOUND THEN NULL;
      END;
      */
      /*
      ****************************************
      RE INTIALIZE VARIABLES FROM net_hdr
      WHICH MIGHT HAVE CHANGED
      AFTER OPENING THE CURSOR WHILE
      PROCESSING THE COMPONENTS FOR CPO
      ****************************************
      */
      -- PRD 1026-2
      -- Cheema bug fix 12 26 07
      --    SELECT mrp_rem_on_ord_qty,mrp_rem_req_qty INTO my_on_ord_qty,my_req_qty
      SELECT MRP_REM_ON_ORD_QTY
            ,MRP_REM_REQ_QTY
            ,MRP_SUB_MOV_SUP_QTY
            ,MRP_SUB_NON_MOV_SUP_QTY
            ,MRP_SUB_DEMAND_QTY INTO MY_ON_ORD_QTY
            ,MY_REQ_QTY
            ,G_SUB_HDR_QTY_REC.MOV_SUP_QTY
            ,G_SUB_HDR_QTY_REC.NON_MOV_SUP_QTY
            ,G_SUB_HDR_QTY_REC.DEMAND_QTY
        FROM net_hdr
       WHERE ROWID = HDR.ROWID FOR UPDATE ;

        IF g_renetting  = 'Y' THEN
          delete mrp_exc
            WHERE(ccn = my_ccn) AND (mps_type = my_mps_type) AND(mrp_cycle_id = my_cycle) AND
           (item = my_item )   AND (revision = my_revision) AND type_ in ('CAN', 'RSIN', 'RSOU','OVER');
        END IF;

      -- PRD 1026-2
      /*SELECT MRP_REM_ON_ORD_QTY,MRP_REM_REQ_QTY INTO MY_ON_ORD_QTY,MY_REQ_QTY
      FROM net_hdr
      WHERE ROWID = HDR.ROWID ;*/ -- PRD 1026
      /* ************* PROCESS NET DETAIL ROWS FOR THE ITEM ********* */
      BEGIN
         --MRD 772
       --g_ml_maxstk := hdr.maxstock;
      -- g_by_entity := hdr.planning_by_entity ; PRD 32517 moved up
       --g_ent_maxstk:= hdr.entity_max_stock;
         SELECT COUNT(*) INTO my_hdr_last_seq
         FROM net_det
         WHERE (ccn = my_ccn) AND  (mps_type = my_mps_type)  AND (mrp_cycle_id = my_cycle)
            AND (mrp_llc_hdr = '999') AND (mrp_llc = my_llc)    AND (item = my_item) AND (revision = my_revision)
            AND ((ord_qty != 0) OR (mrp_net_seq LIKE '%0/%' AND ent_net_avail_qty <> 0) -- cheema bug fixed 11/13/2003
                OR ( LTRIM(mrp_net_seq) = '0' AND net_avail_qty <> 0)
-- cr29013 ji5 04/21/2004
                  OR ( mrp_net_seq LIKE '%0/%' AND net_avail_qty <> 0));
         IF my_hdr_last_seq > 0 THEN
            /*IF g_by_entity = 'Y' THEN
               MY_ORD_QTY_MULT := hdr.issue_qty_multiple ;
            ELSE
               MY_ORD_QTY_MULT := HDR.ORD_QTY_MULT;
            END IF;*/
            --IF g_by_entity != 'Y' THEN
            IF g_ml_attrib_or_entity != 'Y'  THEN -- PRD 32517
                use_ml_attributes(0);
            END IF;
            -- for debugging only
           /* SELECT mrp_sub_demand_qty INTO g_dem_qty
            FROM  net_hdr
            WHERE CCN = 'A20000' AND MPS_TYPE = ' ' AND MRP_CYCLE_ID = 'ER04'
                AND     item in(  'ER5-1026-A3') ;
            IF g_dem_qty > 5 THEN
              dbms_output.put_line('Netting :item:'||my_item||':dem qty A3:'||g_dem_qty);
            END IF;*/
            IF my_item   in (  'ER5-37919-03')  THEN
              g_debug_no := 2002;
            ELSE
              g_debug_no := 99;
            END IF;
            IF g_renetting != 'Y' THEN --PRD 1026
              delete sub_net
              WHERE ccn = my_ccn AND mps_type = my_mps_type AND mrp_cycle_id = my_cycle
                AND item = my_item AND revision = my_revision;
            END IF;
            msg('Will debug item:'||my_item||':revision:'||my_revision||':llc:'||
                  hdr.mrp_llc||':',2002);
            g_component_is_entity  := component_is_entity; -- PRD 1134

            NET_DET_PROC(HDR.MRP_BEG_NET_AVAIL_QTY);

         END IF;
         MY_FAILED := Smp_Package.CHECK_ABORTED(MY_CCN,MY_MPS_TYPE, MY_CYCLE) ;
         IF MY_FAILED = 'Y' THEN
            Smp_Package.EXCEPTION_PROCEDURE(Glovia.other_crash ); -- abnormal exit
         END IF ;
      END;
      /* ************************************************************ */
      S_OVER_QTY := 0;
      /* *********** CREATE OVER EXCEPTION ************************** */
      --MRd 772
      --IF S_PLAN_HOR_NET_AVAIL > HDR.MAXSTOCK AND MY_OVER_EXC = 'Y' AND g_by_entity = g_4_null THEN
      IF S_PLAN_HOR_NET_AVAIL > HDR.MAXSTOCK AND MY_OVER_EXC = 'Y'
            AND g_ml_attrib_or_entity = g_4_null THEN --PRD 32517
         S_OVER_QTY := S_PLAN_HOR_NET_AVAIL - HDR.MAXSTOCK;
         MY_LAST_EXC_SEQ := MY_LAST_EXC_SEQ + 1;
         INSERT INTO MRP_EXC
            (CCN,MPS_TYPE,MRP_CYCLE_ID,ITEM,REVISION,MRP_EXC_DATE,MRP_EXC_SEQ,
            TYPE_,ORD_QTY)
         VALUES
            (MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_ITEM,MY_REVISION,S_VISIBILITY,
            LPAD(TO_CHAR(EXC_SEQ.NEXTVAL),6),'OVER',S_OVER_QTY);
      END IF;
      /* *************** IF NO DETAILS THEN DELETE net_hdr AND ORPHAN net_det **** */
-- 16053soln start
         SELECT COUNT(*) INTO my_hdr_last_seq
         FROM net_det
         WHERE (ccn = my_ccn) AND  (mps_type = my_mps_type)  AND (mrp_cycle_id = my_cycle)
            AND (mrp_llc_hdr = '999') AND (mrp_llc = my_llc)    AND (item = my_item) AND (revision = my_revision)
            AND ((ord_qty != 0)
           OR (mrp_net_seq LIKE '%0/%' AND ent_net_avail_qty <> 0)
                 OR ( LTRIM(mrp_net_seq) = '0' AND net_avail_qty <> 0)
                 OR ( mrp_net_seq LIKE '%0/%' AND net_avail_qty <> 0));
-- 16053soln END
      IF MY_HDR_LAST_SEQ = 0 THEN
         IF g_cyc_substitute != 'Y' THEN -- PRD 1026
            DELETE net_hdr WHERE ROWID = HDR.ROWID;
            DELETE net_det
            WHERE (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND (MRP_CYCLE_ID = MY_CYCLE)
            AND (MRP_LLC_HDR = '999') AND  (MRP_LLC = MY_LLC) AND (ITEM = MY_ITEM)
            AND (REVISION = MY_REVISION);
       --MRD 772
            DELETE mrenthdr
            WHERE (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND (MRP_CYCLE_ID = MY_CYCLE) AND (MRP_LLC_HDR = '999') -- PRD 32517 typo '9999'
            AND (ITEM = MY_ITEM) AND     (REVISION = MY_REVISION);
        END IF; -- PRD 1026
     ELSE
         /* ************* UPDATE net_hdr WITH NEW VALUES ******************* */
         UPDATE net_hdr SET
            MRP_LLC_HDR = '999', MRP_LAST_NET_SEQ = NVL(MRP_LAST_NET_SEQ, 0 )  + MY_HDR_LAST_SEQ,
            MRP_REM_ON_ORD_QTY = MY_ON_ORD_QTY, MRP_REM_REQ_QTY = MY_REQ_QTY,
            MRP_LAST_EXC_SEQ = NVL(MRP_LAST_EXC_SEQ, 0 ) + MY_LAST_EXC_SEQ,
            MRP_OVERSTOCK_QTY = S_OVER_QTY, MRP_DATA_FOR_PROJ_PO = MY_DATA_FOR_PO,
            MRP_SUB_DEMAND_QTY = g_sub_hdr_qty_rec.demand_qty, -- PRD 1026
            MRP_SUB_LAST_CPO_DATE = g_sub_hdr_qty_rec.last_cpo_date,
            MRP_SUB_MOV_SUP_QTY   = g_sub_hdr_qty_rec.mov_sup_qty,
            MRP_SUB_NON_MOV_SUP_QTY = g_sub_hdr_qty_rec.non_mov_sup_qty,
            MRP_SUB_RENETTING       = ' '
         WHERE ROWID = HDR.ROWID;
         --MRD 772
         --IF g_by_entity = 'Y'
         IF g_ml_attrib_or_entity = 'Y' -- PRD 32517
              AND g_mas_loc_arr.first IS NOT NULL THEN
            forall  i IN g_mas_loc_arr.first..g_mas_loc_arr.last
               UPDATE mrenthdr SET mrp_REM_ON_ORD_QTY = g_ord_qty_arr(i),  mrp_REM_REQ_QTY  = g_req_qty_arr(i),
                  MRP_SUB_DEMAND_QTY      = g_sub_hdr_arr_demand_qty(i), -- PRD 1026-2
                  MRP_SUB_LAST_CPO_DATE   = g_sub_hdr_arr_last_cpo_date(i),
                  MRP_SUB_MOV_SUP_QTY     = g_sub_hdr_arr_mov_sup_qty(i),
                  MRP_SUB_NON_MOV_SUP_QTY = g_sub_hdr_arr_non_mov_sup_qty(i)
               WHERE (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND (MRP_CYCLE_ID = MY_CYCLE) AND (MRP_LLC_HDR = '999')
                  AND mas_loc = g_mas_loc_arr(i) AND (ITEM = MY_ITEM) AND     (REVISION = MY_REVISION);
         END IF;
      END IF;
   END LOOP;--JSC inner loop over synchronize
   IF MY_LLC = PROIV_NULL THEN
      MY_LLC_NUM := 0 ;
   ELSE
      MY_LLC_NUM := MY_LLC_NUM + 1;
   END IF ;
   IF MY_LLC_NUM > MY_MAX_LLC THEN
      MY_LLC_NUM := 999 ;
   END IF ;
   UPDATE mrp_job
      SET LLC = MY_LLC_NUM
         ,TOT_CNT = MY_HDR_ROW_COUNT
         ,LAST_DATE = SYSDATE
         ,LAST_TIME = TO_CHAR(SYSDATE, G_TIME_FMT)
         ,LAST_ITEM = MY_ITEM
         ,LAST_REVISION = MY_REVISION
         , renetting_flag = g_renetting -- PRD 1026
   WHERE ROWID = G_JOB_ROWID ;
   COMMIT ;
   MY_LLC := LPAD(TO_CHAR(MY_LLC_NUM), 3, 0 ) ;
    IF MY_TOT_PROC = 1 OR MY_LLC = '999' THEN
    -- MRD 835-122
    IF my_proc_seq > 1 AND my_tot_proc > 1 THEN -- NUMBER 1 will UPDATE
      GOTO update_no;
    ELSIF my_proc_seq = 1 AND my_tot_proc > 1 THEN -- should UPDATE IF all others have finished
      LOOP
        MY_FAILED := Smp_Package.CHECK_ABORTED(MY_CCN,MY_MPS_TYPE, MY_CYCLE) ;
              IF MY_FAILED = 'Y' THEN -- one of the processes has failed so no UPDATE
                GOTO update_no;
              END IF;
              SELECT  COUNT(LLC)  INTO MY_FINISHED -- check how many finsihed all llc(s)
              FROM mrp_job
              WHERE  LLC = 999 AND CCN = MY_CCN AND  MPS_TYPE = MY_MPS_TYPE
                AND   MRP_CYCLE_ID = MY_CYCLE ;
              IF MY_FINISHED = MY_TOT_PROC THEN -- all have finished
                EXIT ;
              ELSE
                SYS.DBMS_LOCK.SLEEP(5) ; -- still waiting
              END IF ;
          END LOOP ;
        END IF;-- my_proc_seq = 1 AND my_tot_proc = 1 also comes here
        ---- changed 02/28
        UPDATE mrp_cyc SET
            EXP_DATE = SYSDATE, EXP_TIME = TO_CHAR(SYSDATE,'HH24MISS')
        WHERE (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND (MRP_CYCLE_ID = MY_CYCLE);
        UPDATE psi_req a SET (a.ccn, a.mps_type, a.mrp_cycle_id, a.inq_type)  =
          ( SELECT my_ccn, my_mps_type, my_cycle, '900'
              FROM dual)
--            FROM psmrpnet b WHERE a.psi_req = b.psi_req)
--        WHERE a.psi_req = '900' OR a.psi_req= '100';         19797soln
          WHERE (a.inq_type = '900' OR a.inq_type = '100')
            AND exists ( SELECT 'Y'
                           FROM psmrpnet b WHERE a.psi_req = b.psi_req) ;
        COMMIT;
        ---xml messaging
          BEGIN
            SELECT xml_vmi_message INTO
              g_xml_messages FROM ccnadd WHERE ccn = my_ccn;
            IF NVL(g_xml_messages,' ') = 'Y' AND my_mps_type IN ('CUR',' ')  THEN
                U_Bbcpoo.main(my_ccn,my_mps_type,my_cycle);
            END IF;
         END ;
        <<update_no>>
    -- MRD 835-122
        NULL ;
   ELSE
      LOOP
                 MY_FAILED := Smp_Package.CHECK_ABORTED(MY_CCN,MY_MPS_TYPE, MY_CYCLE) ;
                 IF MY_FAILED = 'Y' THEN
                     Smp_Package.EXCEPTION_PROCEDURE(Glovia.other_crash) ; -- abnormal exit
                 END IF ;
                     SELECT  COUNT(LLC)  INTO MY_FINISHED
                FROM mrp_job
                WHERE  LLC >= MY_LLC_NUM
                      AND CCN = MY_CCN
                         AND  MPS_TYPE = MY_MPS_TYPE
                     AND   MRP_CYCLE_ID = MY_CYCLE ;
                IF MY_FINISHED = MY_TOT_PROC THEN
                        EXIT ;
                ELSE
                        SYS.DBMS_LOCK.SLEEP(5) ;
                END IF ;
      END LOOP ;
   END IF ;
END LOOP;
END NET_HDR_PROC;
--MRD 772

/**********************************************************************************************

***********************************************************************************************/
PROCEDURE  ins_excp(p_exc_date DATE,p_excp_type VARCHAR2,p_qty NUMBER,p_mas_loc VARCHAR2,
      p_new_date DATE DEFAULT NULL,p_ord_no VARCHAR2  DEFAULT g_4_null,p_dock_date DATE DEFAULT NULL,
      p_source VARCHAR2 DEFAULT g_4_null,p_ord_line VARCHAR2 DEFAULT g_4_null,p_ord_type VARCHAR2 DEFAULT g_4_null,
      p_loc VARCHAR2 DEFAULT g_4_null,p_src_ccn VARCHAR2 DEFAULT g_4_null,
      p_src_ml VARCHAR2 DEFAULT g_4_null,p_wc VARCHAR2 DEFAULT g_4_null,p_isup_type VARCHAR2 DEFAULT g_4_null,
      p_order_del_num  VARCHAR2 DEFAULT null --prd1113
      ,p_mrp_exc_time VARCHAR2 DEFAULT null ,p_new_time VARCHAR2 DEFAULT null -- PRD 1026
      ,p_dock_del_time VARCHAR2 DEFAULT null)  IS
excep_mas_loc  mas_loc.mas_loc%TYPE;
BEGIN
   my_last_exc_seq := my_last_exc_seq + 1;
   excep_mas_loc := p_mas_loc ;
   --IF p_excp_type IN ('PLAN','PILT') AND g_by_entity = g_4_null THEN
   IF p_excp_type IN ('PLAN','PILT')   AND g_ml_attrib_or_entity = g_4_null THEN -- PRD 32517
    excep_mas_loc   := ' ' ;
   END IF ;
   INSERT INTO mrp_exc(
      ccn,mps_type,mrp_cycle_id,item,revision,mrp_exc_date, mrp_exc_seq,type_,
      pr_rs_date,ord_qty,order_num,mrp_llc, dock_del_date,source,order_line,order_type,
      mas_loc,location,source_ccn,source_mas_loc,wc,isup_type,order_del_num)
    VALUES(
      my_ccn,my_mps_type,my_cycle,my_item,my_revision, p_exc_date,LPAD(TO_CHAR(exc_seq.NEXTVAL),6),p_excp_type,
      p_new_date, p_qty, NVL(p_ord_no,' '),my_llc,p_dock_date,NVL(p_source,' '), NVL(p_ord_line,' ') ,NVL(p_ord_type, ' '),
      excep_mas_loc,DECODE(g_by_entity,'Y',p_loc,g_4_null) ,p_src_ccn,p_src_ml,p_wc ,p_isup_type,nvl(p_order_del_num, ' '));
END ins_excp;
/*
***************************************************************
    PROCESS NET DETAILS
       - NETTING
       - ADDING CPO
        - USING DEL POLICY
        - CREATING RSIN / RSOUT EXECPTIONS
        - CREATING CANCEL EXCEPTIONS
****************************************************************
*/
PROCEDURE NET_DET_PROC(P_BEG_QTY net_hdr.MRP_BEG_NET_AVAIL_QTY%TYPE)
IS
  /* ************ DECLARE LOCAL VARIABLES  *****************/
  -- all variables defined in net_det_proc are visible to all local procedures of net_det_proc like
  -- process_daily, process_ml, process_entity etc.
  START_POINT        VARCHAR2(25);
  S_MRP_DATE          net_det.DUE_DATE%TYPE := g_low_date;
  S_ORD_QTY           net_det.ORD_QTY%TYPE;
  S_NET_AVAIL         net_det.ORD_QTY%TYPE;
  SAVE_NET_AVAIL      net_det.ORD_QTY%TYPE;
  S_CONF_AVAIL        net_det.ORD_QTY%TYPE;
  S_DOCK_DEL_DATE     net_det.DOCK_DEL_DATE%TYPE;
  S_REM_REQ_QTY       net_hdr.MRP_REM_REQ_QTY%TYPE;
  S_SPARE_PART        CHAR;
  S_NEG_NET_AVAIL     net_det.ORD_QTY%TYPE;
  S_DEL_QTY           net_det.ORD_QTY%TYPE;
  S_CPO_REF           net_det.REFERENCE%TYPE;
  S_CPO_REF_LINE      net_det.REF_LINE%TYPE;
  S_CPO_SOURCE        net_det.SOURCE%TYPE;
  S_CPO_DATE          net_det.DUE_DATE%TYPE;
  S_DEL_RANGE         net_det.DUE_DATE%TYPE;
  S_RSIN_DATE         DATE;
  S_RSOUTP            NUMBER;
  S_PQX               net_det.PQX%TYPE;
  S_TEMP_PQX          net_det.PQX%TYPE;
  S_PQ_TYPE           net_det.PQX%TYPE;
  S_TEMP_PQ_TYPE      net_det.PQX%TYPE;
  S_HEADP             NUMBER;
  S_TAILP             NUMBER;
  S_QUEUE_FULL        CHAR;
  S_PQ_PARTIAL        CHAR;
  S_QUEUE_SIZE        NUMBER;
  S_REM_QTY           net_det.ORD_QTY%TYPE;
  SAVE_REQ_QTY        net_det.ORD_QTY%TYPE;
  S_IST_PARTIAL       CHAR;
  S_PR_RS_DATE        MRP_EXC.PR_RS_DATE%TYPE;
  S_EXC_COUNT         NUMBER;
  OUT_CPO_QTY         net_det.ORD_QTY%TYPE;
  /* *********** DECLARE TABLE TYPE FOR ARRAYS REQUIRED FOR RSIN/RSOUT ********* */
  /* ********** DECLARE RSIN/RSOUT ARRRAYS *************** */
  PQ_QTY              QTY_ARRAY;
  PQ_MRP_DATE         DATE_ARRAY;
  PQ_DOCK_DEL_DATE    DATE_ARRAY;
  PQ_REF              CHAR_ARRAY;
  PQ_REF_LINE         CHAR_ARRAY;
  PQ_ORDER_DEL_NUM    CHAR_ARRAY;   --prd1113
  PQ_SOURCE           CHAR_ARRAY;
  /*** iNTRODUCED THESE 2 LINES AFTER THE CHANGES TO FILE - MRP_EXC ***/
  PQ_ORDER_TYPE       CHAR_ARRAY ;
  PQ_MAS_LOC          CHAR_ARRAY ;
  pq_isup_type        char_array ;
  /*$$*/
  PQ_MOVABLE          CHAR_ARRAY;
  --MRD 772
  pq_suppress         char_array ;
  TYPE ent_typ IS RECORD (
     location             net_det.location%TYPE,
     net_avail_qty        net_det.ord_qty%TYPE := 0 ,
     v_ent_hor_avail_qty  net_det.ord_qty%TYPE := 0);
  TYPE ent_tab_typ IS TABLE OF ent_typ INDEX BY BINARY_INTEGER;

  v_ent_arr         ent_tab_typ;
  v_ent_null_arr    ent_tab_typ;
  v_cur_row         net_det_typ;
  v_null_row        net_det_typ;
  v_xfr_rows        net_det_tabtyp;
  v_null_row_arr    net_det_tabtyp;
  v_net_det_cur     net_det_curtyp; -- cursor on net_det
  v_mas_loc         net_det.mas_loc%TYPE := g_4_null ;
  v_location        net_det.location%TYPE;
  v_wc              net_det.wc%TYPE      := g_4_null ;
  v_entity_date     DATE;
  v_xfr_rows_index  PLS_INTEGER ;
  v_over_qty        item_ccn.maxstock%TYPE;
  v_ent_hor_avail_qty       item_ccn.maxstock%TYPE;
  v_ent_net_avail           net_det.ord_qty%TYPE;
  v_second_pass     BOOLEAN;
  v_partial         BOOLEAN := TRUE;
  v_xfr_rows_read   BOOLEAN;
  v_cpo_type        VARCHAR2(1);
  v_hdr_seq         net_det.mrp_net_seq%TYPE;
  v_mas_loc_s_or_d  VARCHAR2(1);
  v_zero_set        BOOLEAN := FALSE;
  ---- cr FOR NON MOVABLE FOR PIONEER
  NOM_PQ_QTY              QTY_ARRAY;
  NOM_PQ_MRP_DATE         DATE_ARRAY;
  NOM_PQ_DOCK_DEL_DATE    DATE_ARRAY;
  NOM_PQ_REF              CHAR_ARRAY;
  NOM_PQ_REF_LINE         CHAR_ARRAY;
  NOM_PQ_ORDER_DEL_NUM    CHAR_ARRAY;  --prd1113
  NOM_PQ_SOURCE           CHAR_ARRAY;
  NOM_PQ_ORDER_TYPE       CHAR_ARRAY ;
  NOM_PQ_MAS_LOC          CHAR_ARRAY ;
  nom                     NUMBER := 0;
  --PRD 32517 PRD 1134 not being used
  --v_last_ord_qty           net_det.ord_qty%TYPE:= 0 ; -- Bug fix
  --PRD 1026
  --new variables
  s_mrp_time              net_det.due_time%TYPE;
  s_cpo_time              net_det.due_time%TYPE;
  s_pr_rs_time            mrp_exc.pr_rs_time%TYPE;
  s_dock_del_time         net_det.due_time%TYPE;
  s_rsin_time             mrp_exc.pr_rs_time%TYPE;
  pq_mrp_time             char_array;
  pq_cpo_time             char_array;
  pq_pr_rs_time           char_array;
  pq_dock_del_time        char_array;
  v_null_char_arr         char_array;
  v_sub_cpo_added         boolean;
  -- New PROCEDURE

  /***************************************************************************
    サブプログラム
  ****************************************************************************/
  PROCEDURE set_sub_zero(p_qty NUMBER DEFAULT 0 ,p_date date DEFAULT g_low_date  )
  is
  BEGIN
    g_sub_hdr_qty_rec := g_sub_hdr_qty_rec_null;
    g_sub_net_arr_seq := v_null_char_arr;

    IF p_qty < 0 THEN
      g_sub_hdr_qty_rec.demand_qty    := abs(p_qty) ;
    elsif p_qty > 0 THEN
      IF p_date = g_low_date THEN
        g_sub_hdr_qty_rec.mov_sup_qty:= p_qty ;
      ELSE
        g_sub_hdr_qty_rec.non_mov_sup_qty:= p_qty ;
      END IF;
    END IF;

    g_sub_hdr_qty_rec.last_cpo_date   := p_date ;
    v_sub_cpo_added                   := false;
  END set_sub_zero;

  --PRD 1026
  /***************************************************************************
    サブプログラム
  ****************************************************************************/
  FUNCTION open_cursor (p_what VARCHAR2 )  RETURN net_det_curtyp IS -- req
    lv_net_det_cur    net_det_curtyp;
  BEGIN

    IF p_what = g_all_rows THEN -- first pass

      OPEN lv_net_det_cur FOR
          SELECT a.due_date
                ,DECODE(a.source,' PL','Q',a.pqx) pqx
                ,a.source
                ,a.mrp_net_seq
                ,a.ord_qty
                ,a.dock_del_date
                ,a.next_assem
                ,a.reference
                ,a.ref_line
                ,a.move_flag
                ,a.mas_loc
                ,a.order_type
                ,NVL(a.pegged,'N') pegged
                ,a.wc,a.ROWID
                ,a.cpo_auto_conv_type
                ,a.start_date
                ,a.location,nvl(b.mas_loc_type,g_4_null) mas_loc_type
                ,NVL(a.aps_dates_sync,g_4_null)
                ,a.net_avail_qty
                ,a.ent_net_avail_qty
                ,nvl(order_del_num,' ')  --prd1113
                ,due_time,dock_del_time,start_time -- PRD 1026
                ,allow_substitute
                ,cus_buy_loc
                ,demand_customer
                ,sub_bom_useq
                ,sub_priority_asc
                ,next_assem_revision
                ,sub_excl_grp
                ,sub_exc_grp
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                ,a.user_alpha1
        -- 2009/10/22 CR)TAKEUCHI ADD - END
         FROM net_det a
             ,mrenthdr b -- PRD 32517
        WHERE (a.ccn = my_ccn)
         AND  (a.mps_type = my_mps_type)
         AND  (a.mrp_cycle_id = my_cycle)
         AND  (a.mrp_llc_hdr = '999')
         AND (a.mrp_llc = my_llc)
         AND (a.item = my_item)
         AND (a.revision = my_revision)
         AND b.ccn(+) = a.ccn
         AND b.mps_type(+) = a.mps_type
         AND b.mrp_cycle_id(+) = a.mrp_cycle_id
         AND b.mrp_llc_hdr(+) = a.mrp_llc_hdr
         AND b.item(+) = a.item
         AND b.revision(+) = a.revision
         AND b.mas_loc(+) = a.mas_loc
         --ORDER BY DECODE(g_by_entity,g_4_null,g_4_null,mas_loc_type||mas_loc),due_date,pqx,source,mrp_net_seq
         ORDER BY DECODE(g_ml_attrib_or_entity,g_4_null,g_4_null,b.mas_loc_type||a.mas_loc),--PRD 325117
              a.due_date,substr(due_time,1,2), -- PRD 1026 due_time
              a.pqx,a.source,a.mrp_net_seq
         FOR UPDATE of a.net_avail_qty;

    --ELSIF p_what = g_ml_only AND g_by_entity = 'Y' THEN -- second pass entity item

    ELSIF p_what = g_ml_only AND g_ml_attrib_or_entity = 'Y' THEN -- second pass entity item

      OPEN lv_net_det_cur FOR
         SELECT due_date
               ,DECODE(source,' PL','Q',pqx) pqx
               ,source
               ,mrp_net_seq
               ,ord_qty
               ,dock_del_date
               ,next_assem
               ,reference
               ,ref_line
               ,move_flag
               ,mas_loc
               ,order_type
               ,NVL(pegged,'N') pegged
               ,wc
               ,ROWID
               ,cpo_auto_conv_type
               ,start_date
               ,location
               ,mas_loc_type
               ,aps_dates_sync
               ,net_avail_qty
               ,ent_net_avail_qty
               ,nvl(order_del_num, ' ')  --prd1113
               ,due_time,dock_del_time
               ,start_time -- PRD 1026
               ,allow_substitute
               , cus_buy_loc
               , demand_customer
               , sub_bom_useq
               , sub_priority_asc
               ,next_assem_revision
               , sub_excl_grp
               , sub_exc_grp
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                ,user_alpha1
        -- 2009/10/22 CR)TAKEUCHI ADD - END
         FROM net_det
         WHERE (ccn = my_ccn) AND  (mps_type = my_mps_type)  AND (mrp_cycle_id = my_cycle)
         AND (mrp_llc_hdr = '999') AND (mrp_llc = my_llc)    AND (item = my_item) AND (revision = my_revision)
         --AND not( (cpo_auto_conv_type = g_4_null) AND (location != g_4_null) AND (pqx = 'Q'))  -- may not work
         ORDER BY mas_loc,due_date,substr(due_time,1,2),DECODE(source||cpo_auto_conv_type,'CPOD','X',pqx),source,mrp_net_seq
         --order by mas_loc,due_date,pqx,source,mrp_net_seq
         FOR UPDATE;
    --ELSIF p_what = g_ml_only AND g_by_entity = g_4_null THEN -- second pass non entity item

    ELSIF p_what = g_ml_only AND g_ml_attrib_or_entity = g_4_null THEN -- second pass non entity item

      OPEN lv_net_det_cur FOR
         SELECT due_date
                , pqx
                ,source
                ,mrp_net_seq
                ,ord_qty
                ,dock_del_date
                ,next_assem
                ,reference
                ,ref_line
                ,move_flag
                ,mas_loc
                ,order_type
                ,NVL(pegged,'N') pegged
                ,wc
                ,ROWID
                ,cpo_auto_conv_type
                ,start_date
                ,location
                ,mas_loc_type
                ,aps_dates_sync
                ,net_avail_qty
                ,ent_net_avail_qty
                ,nvl(order_del_num, ' ') --prd1113
                ,due_time
                ,dock_del_time
                ,start_time -- PRD 1026
                ,allow_substitute
                , cus_buy_loc
                , demand_customer
                , sub_bom_useq
                , sub_priority_asc
                ,next_assem_revision
                , sub_excl_grp
                , sub_exc_grp
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                ,user_alpha1
        -- 2009/10/22 CR)TAKEUCHI ADD - END
         FROM net_det
         WHERE (ccn = my_ccn) AND  (mps_type = my_mps_type)  AND (mrp_cycle_id = my_cycle)
         AND (mrp_llc_hdr = '999') AND (mrp_llc = my_llc)    AND (item = my_item) AND (revision = my_revision)
         ORDER BY due_date,substr(due_time,1,2), pqx,source,mrp_net_seq
         FOR UPDATE;
    END IF;
    RETURN lv_net_det_cur;
  END open_cursor;

  -- may be possible to use bulk collect in 9.2
  -- Read q demands for CPO(F) which were added to net_det
  -- As net_det cursor is not opened again so they were stored temporarily in s_netdet
  /***************************************************************************
    サブプログラム
  ****************************************************************************/
  PROCEDURE read_xfr_rows IS --req
    CURSOR c1 IS
      SELECT due_date, pqx, source, mrp_net_seq, ord_qty, dock_del_date,
         g_4_null next_assem, reference, ref_line, g_4_null move_flag, mas_loc, order_type, 'N' pegged,
         g_4_null  wc ,  NULL row_id,g_4_null cpo_auto_conv_type,SYSDATE start_date,
         g_4_null location,mas_loc_type,g_4_null aps_dates_sync, net_avail_qty,ent_net_avail_qty,nvl(order_del_num, ' ') --prd1113
         ,due_time,dock_del_time,start_time -- PRD 1026
         ,allow_substitute , cus_buy_loc, demand_customer, sub_bom_useq, sub_priority_asc
         ,next_assem_revision, sub_excl_grp, sub_exc_grp
        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                ,' '
        -- 2009/10/22 CR)TAKEUCHI ADD - END
      FROM s_netdet
      WHERE(ccn = my_ccn) AND (mps_type = my_mps_type) AND (mrp_cycle_id = my_cycle)
      AND item = my_item AND revision = my_revision
      ORDER BY mas_loc,due_date, pqx ,source,mrp_net_seq;
  BEGIN
    v_xfr_rows := v_null_row_arr;
    FOR i IN c1 LOOP
      v_xfr_rows(NVL(v_xfr_rows.last,0) + 1) := i;
    END LOOP;
    v_xfr_rows_index := NVL(v_xfr_rows.first,0);
  END read_xfr_rows;

  /***************************************************************************
    サブプログラム
  ****************************************************************************/
  FUNCTION get_xfr_row(p_date DATE, p_time VARCHAR2 )  RETURN net_det_typ IS --req
    v_return_row net_det_typ ;
  BEGIN
    WHILE v_xfr_rows_index <= NVL(v_xfr_rows.last,-1 ) LOOP --check IF it works
      IF v_xfr_rows(v_xfr_rows_index).mas_loc > v_mas_loc or
         v_xfr_rows(v_xfr_rows_index).due_date > p_date
         or(v_xfr_rows(v_xfr_rows_index).due_date = p_date
              AND v_xfr_rows(v_xfr_rows_index).due_time >= p_time)  THEN
            exit;
      elsif v_xfr_rows(v_xfr_rows_index).mas_loc =  v_mas_loc
         AND v_xfr_rows(v_xfr_rows_index).move_flag = g_4_null
         AND ( v_xfr_rows(v_xfr_rows_index).due_date < p_date
              or (v_xfr_rows(v_xfr_rows_index).due_date = p_date
                 AND v_xfr_rows(v_xfr_rows_index).due_time < p_time)) THEN
            v_return_row := v_xfr_rows(v_xfr_rows_index);
            v_xfr_rows(v_xfr_rows_index).move_flag := 'Y';
            v_xfr_rows_index := v_xfr_rows_index + 1;
            EXIT;
      ELSE
              v_xfr_rows_index := v_xfr_rows_index + 1;      -- 16343soln
         NULL ;-- should never reach here
      END IF;
    END LOOP;
    RETURN v_return_row;
  END get_xfr_row;
  /***************************************************************************
    サブプログラム
  ****************************************************************************/
  PROCEDURE process_ml(i in OUT net_det_typ) is
    -- PRD 1026 New local proceudres ( AND variables also) introduced to manipulate queue handling easier
    --- Over all logic of queue processing AND even of head/tail re,ains same
    v_exc_date date;
    v_exc_time VARCHAR2(6);
    v_sub_avail_qty net_det.ord_qty%TYPE;
    v_sub_source    VARCHAR2(1);

    /***************************************************************************
      サブプログラム
    ****************************************************************************/
    PROCEDURE move(pointer in OUT NUMBER)
    IS
    BEGIN
      IF pointer >= s_queue_size THEN
        pointer := 1;
      ELSE
        pointer := pointer + 1;
      END IF;
    END move;

    /***************************************************************************
      サブプログラム
    ****************************************************************************/
    PROCEDURE move_tail
    is
      old_pointer NUMBER := s_tailp;
    BEGIN
      move(s_tailp);
      IF s_tailp = s_headp THEN
        s_queue_full := 'Y';
        s_tailp := old_pointer;
      END IF;
    END move_tail;

    /***************************************************************************
      サブプログラム
    ****************************************************************************/
    PROCEDURE store_row(p_where integer, p_qty net_det.ord_qty%TYPE DEFAULT s_ord_qty)
    IS
    BEGIN
      pq_qty(p_where)       := p_qty;
      pq_mrp_date(p_where)  := s_mrp_date;
      pq_dock_del_date(p_where) := s_dock_del_date;
      pq_ref(p_where)       := i.reference;
      pq_ref_line(p_where)  := i.ref_line;
      pq_source(p_where)    := i.source;
      pq_movable(p_where)   := i.move_flag;
      pq_mas_loc(p_where)   := i.mas_loc ;
      pq_order_type(p_where):= i.order_type ;
      pq_suppress(p_where)  := i.aps_dates_sync ;
      pq_dock_del_time(p_where) := s_dock_del_time;
      pq_mrp_time(p_where)  := s_mrp_time;
      pq_order_del_num(p_where) := i.order_del_num;     --added for prd1113
    END store_row;

    /***************************************************************************
      サブプログラム
    ****************************************************************************/
    PROCEDURE fill_empty_q
    IS
    BEGIN
      s_pq_type := s_pqx;
      s_headp   := 1;
      s_tailp := 1;
      s_queue_full := ' ';
      s_pq_partial := ' ';
      store_row(s_tailp);
    END fill_empty_q;

    /***************************************************************************
      サブプログラム
    ****************************************************************************/
    PROCEDURE store_sub_net_row
    IS
      k integer ;
    BEGIN
      IF abs(i.ord_qty) > 0 THEN
        k                         := g_sub_net_arr_seq.count + 1 ;
        g_sub_net_arr_seq(k)      :=  i.mrp_net_seq;
        g_sub_net_arr_due_date(k) :=  to_date(to_char(i.due_date,'MMDDYYYY')||trim(i.due_time),'MMDDYYYYHH24MISS');
        g_sub_net_arr_sup_qty(k)  :=  abs(i.ord_qty)  ;
      END IF;
    END store_sub_net_row ;

  -- PRD 1026 old code starts here with some changes
  --- search for "time" or PRD 1026
  BEGIN
  my_hdr_last_seq := my_hdr_last_seq + 1;

    IF I.PEGGED = 'Y' THEN
      GOTO END_OF_NET_DET1;
    END IF;

    s_mrp_date      := i.due_date;
    s_mrp_time      := i.due_time;
    s_ord_qty       := i.ord_qty;

    /* ********** CALCUALTE NET AVIALABLE BASED ON DEMAND OR SUPPLY ********* */
    IF i.pqx = 'Q' OR i.pqx = 'N' THEN
      IF (my_for_dem = 'Y') AND (i.source = 'FOR') AND (my_req_qty > 0) THEN
        IF i.ord_qty > my_req_qty THEN
          s_ord_qty := i.ord_qty - my_req_qty;
          my_req_qty := 0;
        ELSE
          s_ord_qty := 0;
          my_req_qty := my_req_qty - i.ord_qty;
        END IF;
      END IF;

      s_net_avail := s_net_avail - s_ord_qty;

      IF my_cost_method = 'CON' AND i.source = 'FOR' THEN
        s_conf_avail := s_conf_avail - s_ord_qty;
      END IF;

      s_dock_del_date := s_mrp_date;
      s_dock_del_time := s_mrp_time;

      IF my_cost_method != 'CON' THEN
        IF i.pqx = 'N' THEN
          IF i.ord_qty < 0 AND my_on_ord_qty > 0 THEN
            my_on_ord_qty := my_on_ord_qty + i.ord_qty;
          END IF;
        END IF;
      END IF;
    ELSE
      S_ORD_QTY := ROUND(S_ORD_QTY * S_NOT_SCRAP_PCT,4);
      S_NET_AVAIL := S_NET_AVAIL + S_ORD_QTY;

      IF MY_COST_METHOD = 'CON' AND I.PQX = 'X' THEN
        S_CONF_AVAIL := S_CONF_AVAIL + S_ORD_QTY;
      END IF;

      S_DOCK_DEL_DATE := I.DOCK_DEL_DATE;

      IF (MY_COST_METHOD != 'CON' AND I.MOVE_FLAG = 'Y') OR (MY_COST_METHOD = 'CON' AND I.PQX = 'X') THEN
        MY_ON_ORD_QTY := MY_ON_ORD_QTY - I.ORD_QTY;
      END IF;

    END IF;

    /* *********** SAVE S_REM_REQ_QTY FOR DELIVERY POLICY *********** */
    S_REM_REQ_QTY := MY_REQ_QTY;
    IF S_MRP_DATE < S_VISIBILITY THEN
      S_PLAN_HOR_NET_AVAIL := S_NET_AVAIL;
    END IF;

    /* ************** PROCESS RSIN AND  RSOUT QUEUE ******************* */
-- PRD 1026 code adapted FROM CIT to use new local procedures
    BEGIN
      S_RSIN_DATE := NULL;
      S_RSOUTP    := 0;

      IF S_ORD_QTY = 0 OR S_RS_CAN_MSGS != 'Y'  THEN
        GOTO END_RS;
      END IF;
      S_PQX := I.PQX;

      ----- CR for non move pioneer
      IF i.pqx ='P' AND i.move_flag <> 'Y' AND S_PQ_TYPE = 'Q' THEN
        g_rem_on_non_move_qty := g_rem_on_non_move_qty + s_ord_qty ;
        nom_PQ_QTY(nom) := S_ORD_QTY;

        nom_PQ_MRP_DATE(nom) := S_MRP_DATE;
        nom_PQ_DOCK_DEL_DATE(nom) := S_DOCK_DEL_DATE;
        nom_PQ_REF(nom) := I.REFERENCE;
        nom_PQ_REF_LINE(nom) := I.REF_LINE;
        nom_pq_order_del_num(nom) := i.order_del_num;  --added for prd1113
        nom_PQ_SOURCE(nom) := I.SOURCE;
        nom_PQ_MAS_LOC(nom) := I.MAS_LOC ;
        nom_PQ_ORDER_TYPE(nom) := I.ORDER_TYPE ;
        nom := nom + 1;
        GOTO END_RS;
      END IF;

      IF i.pqx = 'Q' THEN
        IF g_rem_on_non_move_qty >= s_ord_qty THEN
          g_rem_on_non_move_qty :=  g_rem_on_non_move_qty -  s_ord_qty;
          GOTO END_RS;
        ELSE
          ----   g_rem_on_non_move_qty  := 0;
          s_ord_qty              := s_ord_qty - g_rem_on_non_move_qty ;
          g_rem_on_non_move_qty  := 0;
        END IF;
      END IF;
------- END CR for non move pioneer
      IF S_ORD_QTY < 0 THEN
        IF S_PQX = 'N' THEN
          S_ORD_QTY := (0 - S_ORD_QTY);
          S_PQX := 'P';
          S_DOCK_DEL_DATE := NULL;
        ELSE
          GOTO END_RS;
      END IF;
    END IF;

    /* ******* S_TEMP_PQX AND S_TEMP_PQ_TYPE ARE USED TO SIMULATE CASE STATEMENT *********** */
    S_TEMP_PQX := S_PQX; -- row
    S_TEMP_PQ_TYPE := S_PQ_TYPE; -- Q

    -- supplies
    IF S_TEMP_PQX = 'P' THEN
      IF S_TEMP_PQ_TYPE = ' ' THEN
        fill_empty_q;
       elsif S_TEMP_PQ_TYPE = 'P' THEN -- supply Q
        IF S_QUEUE_FULL = 'Y' THEN
          PQ_QTY(S_TAILP) := PQ_QTY(S_TAILP) + S_ORD_QTY;
        ELSE
          move_tail;
        IF S_QUEUE_FULL = 'Y' THEN
          PQ_QTY(S_TAILP) := PQ_QTY(S_TAILP) + S_ORD_QTY;
        ELSE
          store_row(s_tailp);
        END IF;
      END IF;
    elsif S_TEMP_PQ_TYPE = 'Q' THEN
      IF NOT(CHECK_NULL(S_DOCK_DEL_DATE)) THEN
        S_RSIN_DATE := PQ_MRP_DATE(S_HEADP);  -- new supply date
        S_RSIN_time := PQ_MRP_time(S_HEADP);
        IF CHECK_NULL(S_RSIN_DATE) THEN
          S_RSIN_DATE := MY_AS_OF_DATE;
          s_rsin_time := g_low_time;
        END IF;
      END IF;

      S_REM_QTY := S_ORD_QTY;

      WHILE (S_REM_QTY != 0) -- consume demands till supply exhausted
      LOOP
        S_REM_QTY := S_REM_QTY - PQ_QTY(S_HEADP);
        IF S_REM_QTY < 0 THEN -- demand in excess store at head
          PQ_QTY(S_HEADP) := (0 - S_REM_QTY);
          EXIT;
        ELSE
          S_PQ_PARTIAL := ' ';
          S_QUEUE_FULL := ' ';
          IF S_HEADP = S_TAILP THEN -- empty Q
            S_HEADP := S_HEADP + 1; -- should be 1
            S_TAILP := S_TAILP  + 1;
            IF S_REM_QTY = 0 THEN
              S_PQ_TYPE := ' ';
            ELSE
              S_PQ_TYPE := S_PQX;
              S_PQ_PARTIAL := 'Y';
              store_row(s_headp, s_rem_qty);
            END IF;

            exit;
          END IF;
          move(s_headp);
        END IF;-- supply suffcient or greater
      END LOOP;
    END IF;-- Q is demand
  END IF; -- row is supply
  IF S_TEMP_PQX = 'Q' THEN -- row is demand
    IF S_TEMP_PQ_TYPE = ' ' THEN
      fill_empty_q;
    elsif S_TEMP_PQ_TYPE = 'Q' THEN -- demand Q
      IF (S_MRP_DATE = PQ_MRP_DATE(S_TAILP) AND S_MRP_time = PQ_MRP_time(S_TAILP)) OR S_QUEUE_FULL = 'Y' THEN
        PQ_QTY(S_TAILP) := PQ_QTY(S_TAILP) + S_ORD_QTY;
      ELSE
        move_tail;

        IF S_QUEUE_FULL = 'Y' THEN
          PQ_QTY(S_TAILP) := PQ_QTY(S_TAILP) + S_ORD_QTY;
        ELSE
          store_row(s_tailp);
        END IF;
      END IF;
    elsif S_TEMP_PQ_TYPE = 'P' THEN -- Supply Q, satisfy row demand AND create OUT excp
      S_RSOUTP := S_HEADP; -- pointer in the queue FROM WHERE OUT excp are to be created
      S_IST_PARTIAL := S_PQ_PARTIAL;
      S_REM_QTY := S_ORD_QTY;
      WHILE (S_REM_QTY != 0)
      LOOP
        S_REM_QTY := S_REM_QTY - PQ_QTY(S_HEADP);
        IF S_REM_QTY < 0 THEN -- supply remains on Q
-- 24636soln start
--            S_REM_QTY := (0 - S_REM_QTY);
--            S_PQ_PARTIAL := 'Y'; -- supply partialy used cannot be OUT by next demand
--            PQ_QTY(S_HEADP) := S_REM_QTY ;
          IF S_PQ_TYPE = 'P' THEN
            S_REM_QTY := (0 - S_REM_QTY);
            S_PQ_PARTIAL := 'Y';
          ELSE
            PQ_QTY(S_HEADP) := (0 - S_REM_QTY);
          END IF;
-- 24636soln END
          EXIT;

        ELSE -- unsatisfied demand
          S_PQ_PARTIAL := ' ';
          S_QUEUE_FULL := ' ';
          IF S_HEADP = S_TAILP THEN -- Q empty
            S_HEADP := S_HEADP + 1; -- should be 1
            S_TAILP := S_TAILP  + 1;
            IF S_REM_QTY = 0 THEN
              S_PQ_TYPE := ' ';
              EXIT;
            ELSE -- Q becomes demand TYPE
              S_PQ_TYPE := S_PQX;
              store_row(s_headp, s_rem_qty);
            END IF;
            EXIT;
          END IF;
          move(S_HEADP);
        END IF;
      END loop;
    END IF;
  END IF;
  /************* END OF RSIN AND RSOUT QUEUE PROCESSING ************************ */
  <<END_RS>>
  /* ************* ADD RSIN EXCEPTION ******************************************* */
--- PRD 1026 code rewritten as per CIT
  IF (NOT(CHECK_NULL(S_RSIN_DATE))) AND MY_RESCH_IN_EXC = 'Y' AND I.MOVE_FLAG = 'Y' THEN

    u_cal_lt(my_ccn
            ,g_defa_wc
            ,my_wrkd_type
            ,s_mrp_date
            ,s_mrp_time
            ,v_exc_date
            ,v_exc_time
            ,s_rsin_days
            ,v_rsin_in_hrs
            ,0
            ,' '
            ,0
            ,' '
            ,0
            ,' '
            ,g_minus,g_cal);

    IF ((v_exc_date > s_rsin_date ) or ((g_plan_at_hour = 'Y') AND (v_exc_date = s_rsin_date) AND v_exc_time > s_rsin_time)) THEN
      S_PR_RS_DATE := S_RSIN_DATE;
      S_PR_RS_time := S_RSIN_time;
                  u_cal_lt(my_ccn, g_defa_wc, my_wrkd_type,s_pr_rs_date, s_pr_rs_time, s_pr_rs_date, s_pr_rs_time,
                      my_dts_lt_days, ' ', my_dts_lt_hrs, 'Y', 0, ' ',0,' ',g_minus,g_cal);
                  -- S_PR_RS_DATE := CAL_DATE(MY_CCN,S_PR_RS_DATE,- MY_DTS_LT,MY_WRKD_TYPE);
                  IF g_plan_at_hour != 'Y' THEN
                    s_pr_rs_time := null;
                  END IF;
                  IF I.SOURCE = 'SUP' THEN
                    MY_ISUP_TYPE  := SUBSTR(I.REF_LINE,1,3);
                    MY_ORDER_LINE := ' ';
                  ELSE
                    MY_ISUP_TYPE  := ' ';
                    MY_ORDER_LINE := I.REF_LINE;
                    MY_ORDER_DEL_NUM := I.ORDER_DEL_NUM;  --added on for prd1113
                  END IF;
                  IF I.SOURCE = 'CO' THEN
                    MY_ORDER_TYPE := 'C';
                  ELSIF I.SOURCE = 'FPO' THEN
                    MY_ORDER_TYPE := 'F';
                  ELSIF I.SOURCE = 'PO' THEN
                    MY_ORDER_TYPE := 'P';
                  ELSIF I.SOURCE = 'WO' THEN
                    MY_ORDER_TYPE := 'W';
                  ELSE
                    MY_ORDER_TYPE := ' ';
                  END IF;
                  --MRD 772 PRD 1023
                  IF g_SUPP_RESC_APS_SYNC = g_4_null or i.APS_DATES_SYNC = g_4_null THEN
                    ins_excp(s_dock_del_date,'RSIN',i.ord_qty,i.mas_loc,p_new_date=>s_pr_rs_date,
                      p_ord_no=>i.reference, p_source=>i.source,p_ord_line=>my_order_line,
                      p_ord_type=>my_order_type,p_isup_type=>my_isup_type, p_mrp_exc_time=>s_dock_del_time,
                      p_new_time=>s_pr_rs_time,p_order_del_num=>i.order_del_num); --del_num added on for prd1113
                  END IF;
                END IF;
            END IF;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
   END;
   /* *********** UPDATE net_det WITH NET AVAILABLE AT THIS POINT *************************** */
   -- UPDATE moved to process_row so that both ent AND Ml available qty(s can be updated
   --IF not g_cpo_added  THEN
      --UPDATE net_det SET NET_AVAIL_QTY = S_NET_AVAIL WHERE ROWID = i.row_id;
   --END IF;
   /*
   **********************************************
       CALCULATE NEGATIVE AVAILABLE
        FOR DEMANDS BASED ON
        NET AVAIL AND FUTURE SUPPLIES
   **********************************************
   */
   IF I.PQX = 'Q' THEN
      S_SPARE_PART := ' ';
      S_CPO_REF    := g_4_null;
      IF MY_COST_METHOD = 'CON' THEN
         S_NEG_NET_AVAIL := S_CONF_AVAIL + ROUND(MY_ON_ORD_QTY * S_NOT_SCRAP_PCT,4);
      ELSE
         IF MY_PHANTOM = 'Y' AND MY_SPARE = 'Y' AND (I.NEXT_ASSEM != ' ' OR I.SOURCE = 'DEP' OR I.CPO_TYPE = 'D') THEN
            S_SPARE_PART := 'Y';
            S_NEG_NET_AVAIL := (0 - I.ORD_QTY);
         ELSE
            S_NEG_NET_AVAIL := S_NET_AVAIL + ROUND(MY_ON_ORD_QTY * S_NOT_SCRAP_PCT,4);
         END IF;
      END IF;
      /* ************* IF CPO IS REQUIRED, ADD A CPO.  ALSO USE THE DELIVERY POLIC ********** */
    IF g_renetting != 'Y' THEN -- PRD 1026
      IF S_NEG_NET_AVAIL < 0 AND S_MRP_DATE >= MY_PLAN_FENCE_DATE THEN
         S_NEG_NET_AVAIL := (0 - S_NEG_NET_AVAIL);
         S_DEL_QTY := S_NEG_NET_AVAIL;
         -- PRD 1026 'CPO' removed FROM the list 03/07
         IF i.source in ('IND','DEP','PRD','SO') THEN -- PRD 1026
                v_sub_source := 'O';-- Sub Options
            ELSE
                v_sub_source := ' '; -- No Sub Options
            END IF;
         IF I.SOURCE = 'PLN' THEN
            S_CPO_REF := 'PLAN';
            S_CPO_REF_LINE := ' ';
         ELSE
            S_CPO_REF := I.REFERENCE;
            S_CPO_REF_LINE := I.REF_LINE;
         END IF;
         S_CPO_SOURCE := I.SOURCE;
         S_CPO_DATE   := I.DUE_DATE;
         s_cpo_time   := i.due_time;
         IF Glovia_To_Number(TO_CHAR(S_CPO_DATE,'j')) - g_proiv_date_offset = MY_BASE_DAY THEN
            S_CPO_DATE := MY_AS_OF_DATE;
            S_CPO_time := g_low_time;
         END IF;
  --PRD 1026
         g_parent_allow_sub := i.allow_substitute ;
         v_sub_avail_qty := 0 ;
         OUT_CPO_QTY := 0;
         msg('Before subs:reqd'||s_del_qty||':',1003);
         IF g_cyc_substitute = 'Y' AND i.allow_substitute = 'Y'    THEN
            g_sub_req_date := to_date(to_char(s_cpo_date,'MMDDYYYY')||trim(s_cpo_time),'MMDDYYYYHH24MISS');
            v_sub_avail_qty := net_sub(s_del_qty, i.sub_excl_grp  , i.sub_priority_asc, i.sub_bom_useq,
            i.demand_customer, i.cus_buy_loc, i.next_assem, i.next_assem_revision, i.mrp_net_seq,v_sub_source,
            i.sub_exc_grp);
            -- Changed 03/04 added i.source
           s_del_qty := s_del_qty - v_sub_avail_qty;
            msg('After subs:reqd'||s_del_qty||':',1003);
         END IF;
         IF s_del_qty <= 0 THEN
            goto no_cpo_x;
         END IF;
         /* CALCULATE CPO QTY BASED ON DELIVERY POLICY ************************** */
         IF MY_DELPOL_DAYS > 0 AND S_SPARE_PART != 'Y' THEN
            IF Glovia_To_Number(TO_CHAR(S_MRP_DATE,'j')) - g_proiv_date_offset = MY_BASE_DAY THEN
               S_DEL_RANGE := MY_AS_OF_DATE + MY_DELPOL_DAYS - 1;
            ELSE
               S_DEL_RANGE := S_MRP_DATE + MY_DELPOL_DAYS - 1;
            END IF;
            /* SCAN DEL POLICY HERE - DONE */
           msg('before delpol:s_del_qty:'||s_del_qty,908);
           MREXPLU_DELPOL(I.DUE_DATE,I.PQX,I.SOURCE,I.MRP_NET_SEQ,S_DEL_RANGE,S_REM_REQ_QTY,
              S_DEL_QTY,S_CPO_REF,S_CPO_REF_LINE,S_CPO_SOURCE,v_mas_loc); --MRD 772
           --s_del_qty := s_del_qty - v_last_ord_qty; PRD 1134
           msg('After delpol:s_del_qty:'||s_del_qty,908);
         END IF;
         /* ************************* CALL TO ADD CPO *************************** */
         OUT_CPO_QTY := 0;
         IF s_del_qty > 0 OR my_order_qty > 0 THEN
            out_cpo_qty := s_del_qty;
            IF v_cpo_type = 'F' THEN
               S_CPO_REF  := 'CPO F';
            END IF;
            --MRD 772
            msg('will create qty:'||out_cpo_qty,908);
            IF out_cpo_qty > 0 THEN
                MREXPLU_ADD_CPO(S_SPARE_PART,S_DEL_QTY,I.ORD_QTY,S_CPO_DATE,S_CPO_REF,S_CPO_REF_LINE,S_CPO_SOURCE,
                  OUT_CPO_QTY,v_cpo_type,p_new_row=>g_net_det_null_row,p_cpo_time=>s_cpo_time); -- PRD 1026 time
            END IF;
            msg('created qty:'||out_cpo_qty,908);
         END IF;
            <<no_cpo_x>>
            out_cpo_qty     := out_cpo_qty + v_sub_avail_qty ;
         S_NET_AVAIL := S_NET_AVAIL + ROUND(OUT_CPO_QTY * S_NOT_SCRAP_PCT,4);
         --- MRD 772
         IF S_MRP_DATE < S_VISIBILITY THEN
               S_PLAN_HOR_NET_AVAIL := S_NET_AVAIL;
         END IF;
         IF MY_COST_METHOD = 'CON' THEN
            S_CONF_AVAIL := S_CONF_AVAIL + ROUND(OUT_CPO_QTY * S_NOT_SCRAP_PCT,4);
         END IF;
         MY_DATA_FOR_PO := 'Y';
         g_cpo_added := TRUE ;
      END IF;
   END IF;
 END IF; -- PRD 1026 renetting
        --PRD 1026-2
        IF v_sub_cpo_added THEN
          set_sub_zero(s_net_avail, to_date(to_char(s_cpo_date,'MMDDYYYY')||trim(s_cpo_time),'MMDDYYYYHH24MISS'));
        ELSE
          IF i.pqx = 'Q' THEN
            g_sub_hdr_qty_rec.demand_qty := g_sub_hdr_qty_rec.demand_qty + i.ord_qty;
          elsif i.pqx = 'P' THEN
            IF i.move_flag = ' ' THEN
              g_sub_hdr_qty_rec.non_mov_sup_qty := g_sub_hdr_qty_rec.non_mov_sup_qty + i.ord_qty;
              store_sub_net_row ;
            ELSE
              g_sub_hdr_qty_rec.mov_sup_qty := g_sub_hdr_qty_rec.mov_sup_qty + i.ord_qty;
            END IF;
          elsif i.pqx = 'N' THEN
            IF i.move_flag = ' ' THEN
              g_sub_hdr_qty_rec.non_mov_sup_qty := g_sub_hdr_qty_rec.non_mov_sup_qty + abs(i.ord_qty);
              store_sub_net_row ;
            ELSE
              g_sub_hdr_qty_rec.mov_sup_qty := g_sub_hdr_qty_rec.mov_sup_qty + abs(i.ord_qty);
            END IF;
          END IF;
        END IF;
  /* **************** CHECK RSOUT EXECPTION AND ADD RSOU EXCEPTIONS IF ANY **************** */
  -- PRD 1026 adapted FROM CIT
   BEGIN
      IF S_RSOUTP != 0 THEN
         IF MY_RESCH_OUT_EXC != 'Y' THEN
            S_EXC_COUNT := 0;
         ELSE
            S_EXC_COUNT := S_HEADP - S_RSOUTP;
            IF S_EXC_COUNT < 0 THEN
               S_EXC_COUNT := S_EXC_COUNT + S_QUEUE_SIZE;
            END IF;
            IF S_PQ_PARTIAL = 'Y' THEN
               S_EXC_COUNT := S_EXC_COUNT + 1;
            END IF;
            IF S_IST_PARTIAL = 'Y' THEN
               S_IST_PARTIAL := ' ';
               S_EXC_COUNT := S_EXC_COUNT - 1;
            ELSE
               IF S_RSOUTP = 1 THEN
                  S_RSOUTP := S_QUEUE_SIZE;
               ELSE
                  S_RSOUTP := S_RSOUTP - 1;
               END IF;
            END IF;
         END IF;
         WHILE S_EXC_COUNT > 0
         LOOP
            S_EXC_COUNT := S_EXC_COUNT - 1;
            IF S_RSOUTP >= S_QUEUE_SIZE THEN
               S_RSOUTP := 1;
            ELSE
               S_RSOUTP := S_RSOUTP + 1;
            END IF;
            IF (PQ_DOCK_DEL_DATE(S_RSOUTP) > S_RSOUT_FIRM_PER_DATE) AND (PQ_MOVABLE(S_RSOUTP) = 'Y') THEN
               u_cal_lt(my_ccn,g_defa_wc,my_wrkd_type,s_mrp_date,s_mrp_time,v_exc_date,v_exc_time,
                        s_rsout_days,v_rsout_in_hrs,0,' ',0,' ',0,' ',g_minus,g_cal);
                IF ((v_exc_date > pq_mrp_date(s_rsoutp)) or
                    ( (g_plan_at_hour = 'Y') AND (v_exc_date = pq_mrp_date(s_rsoutp)) AND
                          v_exc_time > pq_mrp_time(s_rsoutp))) THEN
                  --MY_LAST_EXC_SEQ := MY_LAST_EXC_SEQ + 1;
                  S_PR_RS_DATE := S_MRP_DATE;
                  s_pr_rs_time := s_mrp_time;
                  u_cal_lt(my_ccn, g_defa_wc, my_wrkd_type,s_pr_rs_date, s_pr_rs_time, s_pr_rs_date, s_pr_rs_time,
                      my_dts_lt_days, ' ', my_dts_lt_hrs, 'Y', 0, ' ',0,' ',g_minus,g_cal);
                  IF ((s_pr_rs_date > pq_dock_del_date(s_rsoutp)) or
                    ( (g_plan_at_hour = 'Y') AND (s_pr_rs_date = pq_dock_del_date(s_rsoutp))
                          AND (s_pr_rs_date > pq_dock_del_date(s_rsoutp)))) THEN
                    IF PQ_SOURCE(S_RSOUTP) = 'SUP' THEN
                      MY_ISUP_TYPE  := SUBSTR(PQ_REF_LINE(S_RSOUTP),1,3);
                      MY_ORDER_LINE := ' ';
                    ELSE
                      MY_ISUP_TYPE  := ' ';
                      MY_ORDER_LINE := PQ_REF_LINE(S_RSOUTP);
                      MY_ORDER_DEL_NUM := PQ_ORDER_DEL_NUM(S_RSOUTP);  --added for prd1113
                    END IF;
                    IF PQ_ORDER_TYPE(S_RSOUTP) = 'CO' THEN
                      MY_ORDER_TYPE := 'C';
                    ELSIF PQ_ORDER_TYPE(S_RSOUTP) = 'FPO' THEN
                      MY_ORDER_TYPE := 'F';
                    ELSIF PQ_ORDER_TYPE(S_RSOUTP) = 'PO' THEN
                      MY_ORDER_TYPE := 'P';
                    ELSIF PQ_ORDER_TYPE(S_RSOUTP) = 'WO' THEN
                      MY_ORDER_TYPE := 'W';
                    ELSE
                      MY_ORDER_TYPE := ' ';
                    END IF;
                  --MRD 772
                    IF g_SUPP_RESC_APS_SYNC = g_4_null or pq_suppress(S_RSOUTP) = g_4_null THEN
                      ins_excp(pq_dock_del_date(s_rsoutp),'RSOU',round(pq_qty(s_rsoutp) / s_not_scrap_pct,4),
                        pq_mas_loc(s_rsoutp),p_new_date=>s_pr_rs_date,p_ord_no=>pq_ref(s_rsoutp),
                        p_source=>pq_source(s_rsoutp),p_ord_line=>my_order_line,p_ord_type=>my_order_type,
                        p_isup_type=>my_isup_type, p_mrp_exc_time=>pq_dock_del_time(s_rsoutp), p_new_time=>s_pr_rs_time);
                    END IF;
                  END IF;
                END IF;
            END IF;
         END LOOP;
         IF S_REM_QTY > 0 THEN
            PQ_QTY(S_HEADP) := S_REM_QTY;
         END IF;
         IF S_PQ_TYPE = 'Q' THEN
            PQ_MRP_DATE(S_HEADP) := S_MRP_DATE;
            PQ_DOCK_DEL_DATE(S_HEADP) := S_DOCK_DEL_DATE;
            pq_dock_del_time(s_headp) := s_dock_del_time;
         END IF;
      END IF;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
   END;
   /* *********** END OF RSOUT PROCESSING ******************* */
   <<END_OF_NET_DET1>>
   NULL;
END process_ml ;


PROCEDURE process_entity(p_qty IN OUT NUMBER) IS --req
BEGIN
   IF v_ent_arr.first IS NULL THEN
      RETURN;
   END IF;
   FOR i IN v_ent_arr.first..v_ent_arr.last
   LOOP
      IF v_ent_arr(i).location = v_location THEN
         IF SUBSTR(LTRIM(v_cur_row.mrp_net_seq),1,2) = '0/' THEN
            v_ent_arr(i).net_avail_qty := v_cur_row.ent_net_avail_qty  ;
         ELSE
            v_ent_arr(i).net_avail_qty := v_ent_arr(i).net_avail_qty  - p_qty ;
         END IF;
         p_qty := v_ent_arr(i).net_avail_qty;
         IF v_cur_row.due_date < s_visibility THEN
            v_ent_arr(i).v_ent_hor_avail_qty :=  p_qty ;-- test the new logic
         END IF;
         EXIT;
      END IF;
   END LOOP;
   /*
   IF v_cur_row.due_date < s_visibility THEN
      v_ent_hor_avail_qty := s_net_avail ;
   END IF;
  */
END process_entity;
PROCEDURE process_row( j IN OUT net_det_typ, p_from CHAR DEFAULT 'C') IS --req
  v_avail_qty  net_det.ord_qty%TYPE;
BEGIN
  /*IF p_from != 'D' THEN
    v_last_ord_qty := 0 ;
    END IF; PRD 1134 */
  v_location := NVL(j.location,g_4_null);
  s_mrp_date := j.due_date;

  IF v_location = g_4_null  OR j.cpo_type = 'D' THEN -- ml row
    IF SUBSTR(LTRIM(j.mrp_net_seq),1,2) != '0/' THEN
      v_avail_qty := 0 ;
      process_ml(j);
    END IF;
  ELSE

    IF j.source = ' PL' THEN
      process_ml(j);
      v_avail_qty :=  - j.ord_qty;
      process_entity(v_avail_qty);
    ELSE
      v_avail_qty := j.ord_qty;
      process_entity(v_avail_qty);
    END IF;
  END IF;

  IF p_from = 'C' THEN
    -- not updated WHEN CPO(D) is being processed. Ent qty already updated while creating row in net_det AND ML qty updated in second pass
    UPDATE net_det SET ent_net_avail_qty = v_avail_qty, net_avail_qty     = s_net_avail
      WHERE ROWID = j.row_id;
  END IF;
END process_row;
-- used for creating CPO(D) AND presenting the new net_det row to process_row
-- also IF xfr_rows have been read THEN xfr rows for that ML between p_date AND p_till_date are
-- presented to process_row
PROCEDURE   process_daily(p_date DATE,p_till_date DATE,p_time VARCHAR2 , p_till_time VARCHAR2  )   IS -- req
-- p_till_date is the date of next row in net_det which is not processed as yet
-- there could be xfr demand records for dates greater than p_date but less than p_till_date
v_cpo_qty     net_det.ord_qty%TYPE;
v_ty_qty      net_det.ord_qty%TYPE;
v_new_row     net_det_typ;
--PRD 1134 bug fix delivery days intefere with CPO(X) qty to be created
-- Earlier attempt using v_last_ord_qty fails so a new solution
v_to_be_created_qty      net_det.ord_qty%TYPE := 0;
BEGIN
   IF v_ent_arr.first IS not NULL THEN -- PRD 32517 code re-arranged
      FOR i IN v_ent_arr.first..v_ent_arr.last
      LOOP
          IF v_ent_arr(i).net_avail_qty < 0 THEN
              v_cpo_qty := - v_ent_arr(i).net_avail_qty ;
              IF my_spare = 'Y' AND my_phantom = 'Y' THEN
                  v_partial := FALSE;
              END IF ;
              IF v_partial AND s_net_avail > 0 AND my_ord_qty_mult > 0 THEN
                  v_ty_qty  := MOD(s_net_avail , my_ord_qty_mult);
                  v_partial := FALSE ;
                  WHILE v_ty_qty < v_cpo_qty
                  LOOP
                      v_ty_qty := v_ty_qty + my_ord_qty_mult;
                  END LOOP;
                  v_cpo_qty :=   v_ty_qty ;
              ELSIF my_ord_qty_mult != 0 AND MOD(v_cpo_qty , my_ord_qty_mult) != 0  THEN
                  v_cpo_qty := ROUND((1 + TRUNC(v_cpo_qty / my_ord_qty_mult)) * my_ord_qty_mult,4);
              END IF;
              g_location := v_ent_arr(i).location;
              mrexplu_add_cpo(' ', v_cpo_qty,v_cpo_qty,p_date,'Dummy', NULL, 'DUM',v_cpo_qty, 'D',
               v_ent_arr(i).net_avail_qty,v_new_row, p_cpo_time=>p_time  );
              v_ent_arr(i).net_avail_qty := v_ent_arr(i).net_avail_qty  + v_cpo_qty ;
              v_ent_arr(i).v_ent_hor_avail_qty  := v_ent_arr(i).net_avail_qty ;
              v_to_be_created_qty := v_to_be_created_qty + v_cpo_qty ; -- PRD 1134 bug fix
              --process_row(v_new_row,'D');
          END IF ;
      END LOOP;
      IF v_to_be_created_qty > 0 THEN --PRD 1134
        v_new_row.ord_qty := v_to_be_created_qty;
        process_row(v_new_row,'D');
     END IF;
   END IF; -- PRD 32517 END re-arrange
    -- Load XFR CPO(s) FROM Demanding mas_loc(s) on this mas_loc
   IF v_xfr_rows_read THEN
      LOOP -- exit WHEN no more xfr cpo for this mas_loc with date < p_till_date
         v_new_row := get_xfr_row(p_till_date, p_till_time);
         IF v_new_row.due_date IS NULL THEN -- IF get_xfr_row didn't get a xfr ROW
            EXIT;
         ELSE
            process_ml(v_new_row);
         END IF;
      END LOOP;
   END IF;
END process_daily;
PROCEDURE cancel_excp IS
BEGIN
   /* CHECK FOR CANCEL EXCEPTIONS AND ADD IF ANY ************ */
   S_EXC_COUNT := S_TAILP - S_HEADP;
   IF S_EXC_COUNT < 0 THEN
      S_EXC_COUNT := S_EXC_COUNT + S_QUEUE_SIZE;
   END IF;
   IF S_PQ_PARTIAL != 'Y' THEN
      S_EXC_COUNT := S_EXC_COUNT + 1;
      IF S_HEADP = 1 THEN
         S_HEADP := S_QUEUE_SIZE;
      ELSE
         S_HEADP := S_HEADP - 1;
      END IF;
   END IF;
   WHILE S_EXC_COUNT > 0
   LOOP
      S_EXC_COUNT := S_EXC_COUNT - 1;
      IF S_HEADP >= S_QUEUE_SIZE THEN
         S_HEADP := 1;
      ELSE
         S_HEADP := S_HEADP + 1;
      END IF;
      IF (CHECK_NULL(PQ_DOCK_DEL_DATE(S_HEADP)) AND (PQ_SOURCE(S_HEADP) <> 'PO'))  THEN
         NULL;
      ELSE
         IF PQ_SOURCE(S_HEADP) = 'SUP' THEN
            MY_ISUP_TYPE  := SUBSTR(PQ_REF_LINE(S_HEADP),1,3);
            MY_ORDER_LINE := ' ';
         ELSE
            MY_ISUP_TYPE  := ' ';
            MY_ORDER_LINE := PQ_REF_LINE(S_HEADP);
            MY_ORDER_DEL_NUM := PQ_ORDER_DEL_NUM(S_HEADP);  --prd1113
         END IF;
         IF PQ_ORDER_TYPE(S_HEADP) = 'CO' THEN
            MY_ORDER_TYPE := 'C';
         ELSIF PQ_ORDER_TYPE(S_HEADP) = 'FPO' THEN
            MY_ORDER_TYPE := 'F';
         ELSIF PQ_ORDER_TYPE(S_HEADP) = 'PO' THEN
            MY_ORDER_TYPE := 'P';
         ELSIF PQ_ORDER_TYPE(S_HEADP) = 'WO' THEN
            MY_ORDER_TYPE := 'W';
         ELSE
            MY_ORDER_TYPE := ' ';
         END IF;
         --MRD 772
         ins_excp(pq_dock_del_date(s_headp),'CAN',ROUND(pq_qty(s_headp) / s_not_scrap_pct,4),
            pq_mas_loc(s_headp),p_ord_no=>pq_ref(s_headp),p_source=>pq_source(s_headp),
            p_ord_line=>my_order_line, p_ord_type=>my_order_type,p_isup_type=>my_isup_type,
      p_order_del_num=>my_order_del_num); --prd1113
      END IF;
   END LOOP;
END cancel_excp;

PROCEDURE cancel_non_mov_excp
IS
BEGIN
    /* CHECK FOR CANCEL EXCEPTIONS AND ADD IF ANY ************ */
    nom := nom -1;
   WHILE nom > 0
   LOOP
     IF g_rem_on_non_move_qty < nom_pq_qty(nom) THEN
      EXIT;
     ELSE
      IF (CHECK_NULL(nom_PQ_DOCK_DEL_DATE(nom)) AND (nom_PQ_SOURCE(nom) <> 'PO'))  THEN
         NULL;
      ELSE
         IF nom_PQ_SOURCE(nom) = 'SUP' THEN
            MY_ISUP_TYPE  := SUBSTR(nom_PQ_REF_LINE(nom),1,3);
            MY_ORDER_LINE := ' ';
         ELSE
            MY_ISUP_TYPE  := ' ';
            MY_ORDER_LINE := nom_PQ_REF_LINE(nom);
          my_order_del_num := nom_pq_order_del_num(nom);   --prd1113
         END IF;
         IF nom_PQ_ORDER_TYPE(nom) = 'CO' THEN
            MY_ORDER_TYPE := 'C';
         ELSIF nom_PQ_ORDER_TYPE(nom) = 'FPO' THEN
            MY_ORDER_TYPE := 'F';
         ELSIF nom_PQ_ORDER_TYPE(nom) = 'PO' THEN
            MY_ORDER_TYPE := 'P';
         ELSIF nom_PQ_ORDER_TYPE(nom) = 'WO' THEN
            MY_ORDER_TYPE := 'W';
         ELSE
            MY_ORDER_TYPE := ' ';
         END IF;
         --MRD 772
         ins_excp(nom_pq_dock_del_date(nom),'CAN',ROUND(nom_pq_qty(nom) / s_not_scrap_pct,4),
            nom_pq_mas_loc(nom),p_ord_no=>nom_pq_ref(nom),p_source=>nom_pq_source(nom),
            p_ord_line=>my_order_line, p_ord_type=>my_order_type,p_isup_type=>my_isup_type,
      p_order_del_num=>my_order_del_num);  --prd1113
      END IF;
      g_rem_on_non_move_qty := g_rem_on_non_move_qty -  nom_pq_qty(nom);
      nom := nom -1;
    END IF;
   END LOOP;
END cancel_non_mov_excp;
-- test again
PROCEDURE  ent_over_excp IS
BEGIN
   IF v_ent_arr.first IS NULL THEN
      RETURN;
   END IF;
   FOR i IN v_ent_arr.first..v_ent_arr.last
   LOOP
      IF v_ent_arr(i).v_ent_hor_avail_qty > g_ent_maxstk THEN
         v_over_qty := v_ent_arr(i).v_ent_hor_avail_qty - g_ent_maxstk;
         ins_excp(s_visibility,'OVER',v_over_qty,v_mas_loc,p_loc=>v_ent_arr(i).location);
      END IF ;
   END LOOP;
END  ent_over_excp;
-- all processing for the old ML
PROCEDURE new_mas_loc  IS --req
BEGIN
    IF g_renetting != 'Y' THEN --PRD 1026
      IF g_sub_net_arr_seq.count > 0 THEN
      forall  i in g_sub_net_arr_seq.first..g_sub_net_arr_seq.last
        insert INTO sub_net(ccn , mps_type, mrp_cycle_id, item, revision,
          mrp_net_seq, due_date, supply_qty, mas_loc )
        values(my_ccn, my_mps_type, my_cycle, my_item, my_revision,
          g_sub_net_arr_seq(i), g_sub_net_arr_due_date(i), g_sub_net_arr_sup_qty(i), v_mas_loc);
      g_sub_net_arr_seq := v_null_char_arr;
      END IF;
    END IF;
  --IF g_by_entity = g_4_null THEN
    IF g_ml_attrib_or_entity = g_4_null  THEN -- PRD 32517
     IF s_pq_type = 'P' AND my_cancel_exc = 'Y'   THEN
        cancel_excp ;
     END IF;
     IF my_cancel_exc = 'Y' AND g_rem_on_non_move_qty > 0 THEN
       cancel_non_mov_excp;
     END IF;
 ELSE
      process_daily(s_mrp_date,g_high_date,s_mrp_time, g_high_time);
      IF s_pq_type = 'P' AND my_cancel_exc = 'Y'   THEN
        cancel_excp ;
     END IF;
    IF my_cancel_exc = 'Y' AND g_rem_on_non_move_qty > 0 THEN
       cancel_non_mov_excp;
     END IF;
      IF  MY_OVER_EXC = 'Y' THEN
         IF S_PLAN_HOR_NET_AVAIL > g_ml_maxstk THEN
            v_over_qty := s_plan_hor_net_avail - g_ml_maxstk;
            ins_excp(s_visibility,'OVER',v_over_qty,v_mas_loc);
         END IF;
         ent_over_excp;
      END IF;
      IF g_mas_loc_arr.first IS NULL THEN
         RETURN;
      END IF;
      FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
      LOOP
         IF g_mas_loc_arr(i) = v_mas_loc THEN
            g_sub_hdr_arr_demand_qty(i)     := g_sub_hdr_qty_rec.demand_qty; --PRD 1026
            g_sub_hdr_arr_last_cpo_date(i)  := g_sub_hdr_qty_rec.last_cpo_date;
            g_sub_hdr_arr_mov_sup_qty(i)    := g_sub_hdr_qty_rec.mov_sup_qty;
            g_sub_hdr_arr_non_mov_sup_qty(i):= g_sub_hdr_qty_rec.non_mov_sup_qty; -- END PRD 1026
            g_ord_qty_arr(i) := my_on_ord_qty ;
            g_req_qty_arr(i) := MY_REQ_QTY ;
            EXIT;
         END IF;
      END LOOP;
 END IF;
END new_mas_loc ;
PROCEDURE get_ml_qty IS -- req
v_found BOOLEAN := FALSE;
BEGIN
   IF v_wc = g_4_null THEN
      IF g_mas_loc_arr.first IS NOT NULL THEN
         FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
         LOOP
            IF g_mas_loc_arr(i) = v_mas_loc THEN
                my_req_qty      := g_save_req_qty_arr(i); --MRD 835 bug(2)
                my_on_ord_qty   := g_ord_qty_arr(i);
                s_net_avail     := g_beg_avail_arr(i);
                v_mas_loc_s_or_d := g_mas_loc_s_or_d(i) ;
--                IF v_mas_loc_s_or_d = 'D' THEN
                IF v_mas_loc_s_or_d != 'S' THEN
                  v_cpo_type       := 'F';
                ELSE
                  v_cpo_type       := 'X';
                END IF;
                v_found         := TRUE;
                set_sub_zero(s_net_avail); --PRD 1026
                EXIT;
            END IF;
         END LOOP;
         IF NOT v_found THEN
            my_req_qty      := 0 ;
            my_on_ord_qty   :=  0 ;
            s_net_avail     :=  0;
            v_mas_loc_s_or_d := 'S' ;
            v_cpo_type       := 'X';
         END IF;
      END IF;
   END IF;
END get_ml_qty;

PROCEDURE create_ent IS --req
k INTEGER := 1;
BEGIN
   v_ent_arr := v_ent_null_arr;
   FOR cur IN (
      SELECT location
      FROM mrentity
      WHERE ccn = my_ccn AND mas_loc = v_cur_row.mas_loc
      ORDER BY location)
   LOOP
      v_ent_arr(k).location := cur.location;
      k := K + 1;
   END LOOP;
END create_ent;

PROCEDURE set_zero IS --req
BEGIN
   --IF g_by_entity = 'Y' THEN
    IF g_ml_attrib_or_entity = 'Y'  THEN -- PRD 32517
      IF v_mas_loc != g_4_null AND NOT v_second_pass THEN
         new_mas_loc;
      END IF;
      -- MRD 835
      FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
      LOOP
         IF g_mas_loc_arr(i) = v_cur_row.mas_loc THEN
            use_ml_attributes(i);
            EXIT;
         END IF;
      END LOOP;
      v_wc := v_cur_row.wc;
      g_wc := v_wc;
      v_mas_loc         := v_cur_row.mas_loc;
      g_mas_loc         := v_mas_loc;
      v_location        := v_cur_row.location;
      g_location        := v_location;
      IF NOT v_second_pass THEN
         create_ent;
      END IF;
      get_ml_qty;
      v_partial      := TRUE;
     v_xfr_rows_read   := FALSE;      -- 16343soln
--      IF NOT v_xfr_rows_read AND v_mas_loc_s_or_d = 'S' AND NOT v_second_pass THEN
-- current         IF NOT v_xfr_rows_read AND v_mas_loc_s_or_d != 'D' AND NOT v_second_pass THEN
        IF NOT v_second_pass THEN
         read_xfr_rows;
         v_xfr_rows_read := TRUE;
      END IF;
   ELSE
      s_net_avail := p_beg_qty;
      v_cpo_type  := 'X' ;
   END IF;
   pq_qty            := g_null_qty_arr;
   pq_mrp_date       := g_base_date_arr ;
   pq_dock_del_date  := g_base_date_arr;
   pq_ref            := g_null_char_arr;
   pq_ref_line       := g_null_char_arr;
   pq_order_del_num  := g_null_char_arr;  --prd1113
   pq_source         := g_null_char_arr;
   pq_order_type     := g_null_char_arr;
   pq_mas_loc        := g_null_char_arr;
   pq_isup_type      := g_null_char_arr;
   pq_movable        := g_null_char_arr;
   pq_suppress       := g_null_char_arr;
   nom_pq_qty            := g_null_qty_arr;
   nom_pq_mrp_date       := g_base_date_arr ;
   nom_pq_dock_del_date  := g_base_date_arr;
   nom_pq_ref            := g_null_char_arr;
   nom_pq_ref_line       := g_null_char_arr;
   nom_pq_order_del_num  := g_null_char_arr;  --prd1113
   nom_pq_source         := g_null_char_arr;
   nom_pq_order_type     := g_null_char_arr;
   nom_pq_mas_loc           := g_null_char_arr;
   g_rem_on_non_move_qty   := 0;
   s_conf_avail := 0;
   v_over_qty   := 0 ;
   nom     := 1;
   IF s_net_avail = 0 THEN
      s_pq_type := ' ';
      my_hdr_last_seq := my_hdr_last_seq - 1;
   ELSE
      s_headp := 1;
      s_tailp := 1;
      s_queue_full := ' ';
      s_pq_partial := ' ';

      IF s_net_avail < 0 THEN
         s_pq_type            := 'Q';
         pq_qty(1)            := (0 - s_net_avail);
         pq_mrp_date(1)       := my_as_of_date;
         pq_mrp_time(1)       := g_low_time;        --24064soln
         pq_dock_del_date(1)  := my_as_of_date;
         pq_dock_del_time(1)  := g_low_time;   --24064soln
         v_cur_row.pqx        := 'Q';
      ELSE
         s_pq_type            := 'P';
         pq_qty(1)            := s_net_avail;
         pq_mrp_date(1)       := g_low_date;
         pq_mrp_time(1)       := g_low_time;      --24064soln
         pq_dock_del_date(1)  := g_low_date;
         pq_dock_del_time(1)  := g_low_time;  --24064soln
         v_cur_row.pqx        := 'P';
      END IF;
   END IF;
   save_net_avail := s_net_avail;
   save_req_qty   := MY_REQ_QTY;
   s_mrp_date     := v_cur_row.due_date;
END set_zero;
-- main net_det_proc begins FROM here

  BEGIN
    s_queue_size      := g_queue_size ;
   v_mas_loc         := g_4_null;
   v_xfr_rows_read   := FALSE;
   g_cpo_added       := FALSE;
   v_second_pass     := FALSE;
   --IF g_by_entity != 'Y' THEN
   IF g_ml_attrib_or_entity != 'Y'  THEN -- PRD 32517
      set_zero;
      v_mas_loc    := g_4_null;
        g_save_req_qty_arr(1) := save_req_qty;--MRD 835 bug(2)
   ELSE
      DELETE s_netdet a
      WHERE  (a.ccn = my_ccn)            AND  (a.mps_type = my_mps_type) AND (a.mrp_cycle_id = my_cycle)
         AND (a.mrp_llc_hdr = g_4_null)  AND  (a.mrp_llc = g_4_null)
         AND (a.item    = my_item)       AND  (a.revision = my_revision);
      -- MRD 835 This I/O can be avoided but we will see later
      SELECT a.mas_loc,a.mrp_rem_on_ord_qty, a.mrp_rem_req_qty,a.mrp_beg_net_avail_qty, a.mas_loc_type
      -- MRD 835 bug(2)
      ,a.mrp_rem_req_qty
      bulk collect INTO g_mas_loc_arr,g_ord_qty_arr,g_req_qty_arr,g_beg_avail_arr,g_mas_loc_s_or_d
      ,g_save_req_qty_arr
      FROM mrenthdr a
      WHERE  (a.ccn = my_ccn)              AND  (a.mps_type = my_mps_type) AND (a.mrp_cycle_id = my_cycle)
         AND (a.mrp_llc_hdr = '999')   AND  (a.item    = my_item)      AND (a.revision = my_revision)
      ORDER BY a.item,a.revision,a.mas_loc_type,a.mas_loc ;
   END IF;

   v_net_det_cur := open_cursor(g_all_rows);
   LOOP
      FETCH v_net_det_cur INTO v_cur_row;
      EXIT WHEN v_net_det_cur%NOTFOUND ;
      msg('New Row:'||v_cur_row.mrp_net_seq,1006);
      g_mas_loc_type := v_cur_row.mas_loc_type;

      -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
      g_mps_budget_group := v_cur_row.budget_group;
      -- 2009/10/22 CR)TAKEUCHI ADD - END

      IF g_by_entity != 'Y' THEN -- PRD 1134
        v_cur_row.location := g_4_null;
      END IF;

      IF g_ml_attrib_or_entity != 'Y'  THEN -- PRD 32517
        IF LTRIM(v_cur_row.mrp_net_seq) = '0' THEN -- MRD 835 bug(1)
          v_cur_row.pqx := s_pq_type;
        END IF;

        process_row(v_cur_row);
        IF NOT g_cpo_added THEN-- may not be needed here
          UPDATE net_det SET ent_net_avail_qty = 0, net_avail_qty = s_net_avail   WHERE ROWID = v_cur_row.row_id;
        END IF;
      ELSE
        IF v_mas_loc != v_cur_row.mas_loc THEN
          set_zero ;
          process_ml(v_cur_row);
        ELSE
          IF s_mrp_date != v_cur_row.due_date THEN --AND s_mrp_date > g_low_date THEN
               process_daily(s_mrp_date,v_cur_row.due_date, s_mrp_time, v_cur_row.due_time);
               -- s_mrp_date is due_date of old row
            END IF;
            IF v_cur_row.mrp_net_seq not like '%0/%' -- PRD 1134 old bug fix
                AND (v_cur_row.pqx = 'Q' or v_cur_row.pqx = 'N' ) THEN
              g_reject_seq_arr(v_cur_row.mrp_net_seq) := 1;
            END IF;
            IF v_cur_row.pegged != 'Y' THEN
               process_row(v_cur_row);
            END IF;
         END IF;
      END IF;
   END LOOP;
   --IF g_by_entity = 'Y' THEN -- MRD 835 bug(1)
      new_mas_loc;
   --END IF;
   v_mas_loc := g_4_null;
   -- IF cpo has been added THEN recompute net available
   IF g_cpo_added   THEN
      v_hdr_seq := my_hdr_last_seq;
      v_second_pass := TRUE;
      S_NET_AVAIL := SAVE_NET_AVAIL;
      --IF g_by_entity != 'Y' THEN
      IF g_ml_attrib_or_entity != 'Y'  THEN -- PRD 32517
         set_zero;
         save_req_qty :=  g_save_req_qty_arr(1); -- MRD835 bug(2)
      END IF;
      v_net_det_cur := open_cursor(g_ml_only);
      v_mas_loc := g_4_null;
      LOOP
        FETCH v_net_det_cur INTO v_cur_row;
        EXIT WHEN v_net_det_cur%NOTFOUND;
        IF g_by_entity != 'Y' THEN -- PRD 1134
          v_cur_row.location := g_4_null;
        END IF;
         --IF g_by_entity = 'Y'         AND v_mas_loc != v_cur_row.mas_loc  THEN
        IF g_ml_attrib_or_entity = 'Y' AND v_mas_loc != v_cur_row.mas_loc  THEN --PRD 32517
          set_zero;
        END IF;
         IF v_cur_row.PEGGED = 'Y'
             --OR ( g_by_entity = 'Y'          AND v_cur_row.location != g_4_null AND v_cur_row.pqx = 'Q'PRD 32517
               OR (g_ml_attrib_or_entity = 'Y' AND v_cur_row.location != g_4_null AND v_cur_row.pqx = 'Q'
               AND v_cur_row.cpo_type != 'D' AND v_cur_row.source != ' PL') THEN
               GOTO END_OF_NET_DET2;
         END IF;
         S_ORD_QTY       := v_cur_row.ORD_QTY;
         /* ********** CALCUALTE NET AVIALABLE BASED ON DEMAND OR SUPPLY ********* */
         IF v_cur_row.PQX = 'Q' OR v_cur_row.PQX = 'N' THEN
            IF (MY_FOR_DEM = 'Y') AND (v_cur_row.SOURCE = 'FOR') AND (SAVE_REQ_QTY > 0) THEN
               IF v_cur_row.ORD_QTY > SAVE_REQ_QTY THEN
                  S_ORD_QTY := v_cur_row.ORD_QTY - SAVE_REQ_QTY;
                  SAVE_REQ_QTY := 0;
               ELSE
                  S_ORD_QTY := 0;
                  SAVE_REQ_QTY := SAVE_REQ_QTY - v_cur_row.ORD_QTY;
               END IF;
            END IF;
            S_NET_AVAIL := S_NET_AVAIL - S_ORD_QTY;
         ELSE
            S_ORD_QTY := ROUND(S_ORD_QTY * S_NOT_SCRAP_PCT,4);
            S_NET_AVAIL := S_NET_AVAIL + S_ORD_QTY;
         END IF;
         IF v_cur_row.DUE_DATE < S_VISIBILITY THEN
            S_PLAN_HOR_NET_AVAIL := S_NET_AVAIL;
         END IF;
         UPDATE net_det SET NET_AVAIL_QTY = S_NET_AVAIL ,
                        pqx = DECODE(source||cpo_auto_conv_type,'CPOD','X',pqx)
         WHERE ROWID = v_cur_row.row_id;
         <<END_OF_NET_DET2>>
         NULL;
      END LOOP;
      my_hdr_last_seq :=  v_hdr_seq ;
   END IF;
END NET_DET_PROC;

/*
***********************************************
   PROCEDURE TO CALCULATE CPO QTY
    BASED ON DELIVERY POLICY
***********************************************
*/
-- MRD 772 some modifications
-- PRD 1134 to fix old design flaw g_reject_seq_arr used to reject rows which have already been processed
PROCEDURE MREXPLU_DELPOL(  D_DUE_DATE net_det.DUE_DATE%TYPE,D_PQX net_det.PQX%TYPE,D_SOURCE net_det.SOURCE%TYPE,
                         D_SEQ net_det.MRP_NET_SEQ%TYPE,D_RANGE net_det.DUE_DATE%TYPE,
                         D_REM_REQ_QTY IN OUT net_det.ORD_QTY%TYPE,D_DEL_QTY IN OUT net_det.ORD_QTY%TYPE,
                          D_REF IN OUT net_det.REFERENCE%TYPE,D_REF_LINE IN OUT net_det.REF_LINE%TYPE,
                          D_CPO_SOURCE IN OUT net_det.SOURCE%TYPE,p_mas_loc VARCHAR2 DEFAULT g_4_null) IS
DEL_START_POINT    VARCHAR2(50);-- MRD 772 increased to accomodate new sequence length
v_src_arr      char_array;
v_ord_qty_arr  qty_array;
v_seq_arr      char_array;
--v_ref_arr      char_array;
TYPE del_pol_cur_typ  IS REF CURSOR;
net_del_cur del_pol_cur_typ;
PROCEDURE open_del_cursor(P_START_POINT VARCHAR2,P_END_DATE      net_det.DUE_DATE%TYPE,p_cursor OUT del_pol_cur_typ) IS
BEGIN
   --IF g_by_entity = 'Y' THEN
   IF g_ml_attrib_or_entity = 'Y' THEN -- PRD 32517
      OPEN p_cursor FOR
         SELECT DECODE(SOURCE,'CPO',d_source,source) source,ORD_QTY,mrp_net_seq
         FROM net_det
         WHERE (CCN = MY_CCN) AND  (MPS_TYPE = MY_MPS_TYPE)  AND (MRP_CYCLE_ID = MY_CYCLE)
            AND (MRP_LLC_HDR = '999')     AND (MRP_LLC = MY_LLC)        AND (ITEM    = MY_ITEM)
            AND (REVISION = MY_REVISION)
            AND (TO_CHAR(DUE_DATE,'j') || PQX ||DECODE(SOURCE,'CPO',d_source,source)  || MRP_NET_SEQ >= P_START_POINT)
            AND (DUE_DATE <= P_END_DATE)  AND (NVL(PEGGED,'N') != 'Y')
            AND (PQX IN('Q','N') ) --AND (NVL(location,g_4_null) = g_4_null) PRD 32517 Bug fix
            AND (NOT(MY_COST_METHOD = 'CON' AND SOURCE != 'FOR'))
            /*IGNORE DEPENDENT DEMANDS FOR PHANTOM AND SPARE PARTS*/
            AND (NOT(MY_PHANTOM = 'Y' AND MY_SPARE = 'Y' AND (NEXT_ASSEM != ' ' OR SOURCE = 'DEP')))
            AND (p_mas_loc = g_4_null OR mas_loc = p_mas_loc) -- MRD 772
            AND (nvl(allow_substitute,' ') != 'Y') --PRD 1026
         ORDER BY DUE_DATE,PQX,DECODE(SOURCE,'CPO',d_source,source) ,MRP_NET_SEQ;
   ELSE
      OPEN p_cursor FOR
         SELECT SOURCE,ORD_QTY,mrp_net_seq
         FROM net_det
         WHERE (CCN = MY_CCN) AND  (MPS_TYPE = MY_MPS_TYPE)  AND (MRP_CYCLE_ID = MY_CYCLE)
            AND (MRP_LLC_HDR = '999')     AND (MRP_LLC = MY_LLC)        AND (ITEM    = MY_ITEM)
            AND (REVISION = MY_REVISION)
            AND (TO_CHAR(DUE_DATE,'j') || PQX || SOURCE || MRP_NET_SEQ >= P_START_POINT)
            AND  (DUE_DATE <= P_END_DATE)  AND   (NVL(PEGGED,'N') != 'Y') AND (PQX IN('Q','N'))
            AND (NOT(MY_COST_METHOD = 'CON' AND SOURCE != 'FOR'))
            /*IGNORE DEPENDENT DEMANDS FOR PHANTOM AND SPARE PARTS*/
            AND (NOT(MY_PHANTOM = 'Y' AND MY_SPARE = 'Y' AND (NEXT_ASSEM != ' ' OR SOURCE = 'DEP')))
         ORDER BY DUE_DATE,PQX,SOURCE,MRP_NET_SEQ;
   END IF;
END open_del_cursor;
BEGIN
   IF SUBSTR(LTRIM(d_seq),1,2) = '0/' THEN
      DEL_START_POINT := TO_CHAR(D_DUE_DATE,'j') || D_PQX || D_SOURCE ||LPAD(1,g_seq_len);
   ELSE
      DEL_START_POINT := TO_CHAR(D_DUE_DATE,'j') || D_PQX || D_SOURCE || LPAD(TO_CHAR(Glovia_To_Number(D_SEQ) + 1),g_seq_len);
   END IF;
   open_del_cursor(DEL_START_POINT,D_RANGE,net_del_cur);
   FETCH net_del_cur bulk collect INTO v_src_arr,v_ord_qty_arr,v_seq_arr ;
   -- PRD 1134 some rows rejected
   IF net_del_cur%isopen THEN
      IF v_src_arr.first IS NOT NULL THEN
         FOR i IN v_src_arr.first..v_src_arr.last
         LOOP
            BEGIN
              IF g_reject_seq_arr(v_seq_arr(i)) = 1 THEN
                  null;
              END IF;
            EXCEPTION
              WHEN no_data_found THEN
                IF MY_FOR_DEM = 'Y' AND v_src_arr(i) = 'FOR' AND D_REM_REQ_QTY > 0 THEN
                  IF v_ord_qty_arr(i) > D_REM_REQ_QTY THEN
                    D_DEL_QTY := D_DEL_QTY + v_ord_qty_arr(i) - D_REM_REQ_QTY;
                    D_REM_REQ_QTY := 0;
                  ELSE
                    D_REM_REQ_QTY := D_REM_REQ_QTY - v_ord_qty_arr(i);
                  END IF;
                ELSE
                  D_DEL_QTY := D_DEL_QTY + v_ord_qty_arr(i);
                END IF;
                D_REF := 'PLAN';
                D_REF_LINE := ' ';
                D_CPO_SOURCE := ' ';
            END;
         END LOOP;
      END IF;
      CLOSE net_del_cur;
   END IF;
END MREXPLU_DELPOL;
/* MRD 835
Only attribute used in this proc is demfence, make is selected but not used.
A new index required on net_hdr(ccn,mps_type,mrp_cycle_id,item,revision) or(item, revision)
The code for MRD 772 also had a bug that demfence for the componenet was not being used.
*/
/*
********************************************
  EXPLODE bom FOR CPO AND GENERATE DEMANDS
********************************************
*/
-- PRD 1134 has impact
PROCEDURE MREXPLU_PROC_BOM(B_START_DATE net_det.START_DATE%TYPE,
                           B_CPO_QTY  net_det.ORD_QTY%TYPE,
                           B_CPO_REF  net_det.REFERENCE%TYPE,
                           B_CPO_REF_LINE net_det.REF_LINE%TYPE,
                           p_wc wc.wc%TYPE DEFAULT g_4_null,p_out VARCHAR2,
                           p_start_time VARCHAR2 DEFAULT g_low_time ) -- PRD 1026
IS
  PRAGMA autonomous_transaction;   -- 19799soln

  BO_PQX            net_det.PQX%TYPE;
  BO_MPS_TYPE       net_det.MPS_TYPE%TYPE;
  BO_DUE_DATE       net_det.DUE_DATE%TYPE;
  ON_ORD_QTY        net_hdr.MRP_REM_ON_ORD_QTY%TYPE;
  REQ_QTY           net_hdr.MRP_REM_REQ_QTY%TYPE;
  v_location        loc.location%TYPE;
  v_save_location   loc.location%TYPE;
  v_save_mas_loc    g_mas_loc%TYPE := g_mas_loc;
  v_wc              wc.wc%TYPE;
  v_by_entity       CHAR(1) := g_4_null; --PRD 32517 Ok for PROCEDURE MREXPLU_PROC_BOM
  v_mas_loc_type    CHAR(1) := 'S';
  --MRD 835
  v_def_dem_fence   DATE; -- DEFAULT dem fence
  v_dem_fence       DATE;
  -- PRD 1026
  bo_due_time       net_det.due_time%TYPE;

  CURSOR BOM_CUR(STDATE DATE,CPOQTY net_det.ORD_QTY%TYPE)
  IS
      SELECT bom.COMP_ITEM
            ,bom.COMP_REV
            ,bom.COMP_QTY
            ,bom.LTO
            ,ROUND((CPOQTY * bom.COMP_QTY) / (1 - (bom.COMP_SHRINK_PCT / 100)),4) BO_QTY
            ,ITM.MASTSCHED
            ,ITM.LLC
            ,ITM.PLANNED
            ,itm.make
            ,itm.mat_supply
            ,bom_useq -- PRD 1026
         FROM bom,item_ccn ITM
         WHERE  (bom.CCN = MY_CCN)
         AND    (bom.BCR_TYPE = 'CUR')
         AND    (bom.ITEM = MY_ITEM)
         AND    (bom.REVISION = MY_REVISION)
         AND    (bom.BCR_ALT = ' ')
         -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
         AND (NVL(SUBSTR(bom.user_alpha1,1,1),' ') = ' ')     -- 展開停止フラグ
         -- 2009/10/22 CR)TAKEUCHI ADD - END
         AND    (ITM.CCN = bom.CCN)
         AND    (ITM.ITEM = bom.COMP_ITEM)
         AND    (ITM.REVISION = bom.COMP_REV)
         AND    ((bom.EFFBEG IS NULL) OR (STDATE IS NULL) OR (STDATE >= bom.EFFBEG))
         AND    (bom.COMP_QTY != 0)
         AND    (bom.ALT_COMP = ' ')
         AND    ((bom.EFFEND IS NULL) OR (STDATE IS NULL) OR (STDATE <= bom.EFFEND))
         AND    ((p_out = g_4_null) OR (bom.SUPPLY_ITEM_FLAG = 'Y'))
         AND    (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y')
        --(NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE != 'CUR'))    9279soln
         AND    (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y' AND MY_MPS_TYPE NOT IN ('CUR','SIM')))
         ORDER BY bom.COMP_ITEM
                 ,bom.COMP_REV
                 ,bom.BOM_USEQ ;

BEGIN
  v_by_entity := g_by_entity;
  --IF g_by_entity = 'Y'  THEN
  IF g_component_is_entity = 'Y'  THEN --PRD 1134
    BEGIN
      SELECT location INTO v_save_location
      FROM mrentity
      WHERE ccn = my_ccn AND wc = p_wc;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_save_location := ' ';
    END;
  ELSE
    v_save_location := ' ';
  END IF;

  FOR BO IN BOM_CUR(B_START_DATE,B_CPO_QTY) LOOP
    --MRD 772 check IF it works OK
    IF BO.MASTSCHED = 'Y' AND MY_MODULE = 'MRP' THEN
      ins_excp(MY_AS_OF_DATE,'MSTR',0,g_mas_loc,p_ord_no=>B_CPO_REF,p_source=>'CPO',p_ord_line=>B_CPO_REF_LINE);
    END IF;

    -- PRD 1026
    --BO_DUE_DATE := COMP_DUE_DATE(B_START_DATE,BO.LTO);
    -- BO_DUE_DATE := COMP_DUE_DATE(B_START_DATE,BO.LTO,p_start_time);
    comp_due_date(b_start_date, bo.lto, bo_due_date, bo_due_time,p_start_time,my_mfg_pick_lt,my_mfg_pick_lt_in_hrs);

    msg('FROM comp due_time:'||bo_due_time||':',1001);

    IF MY_MODULE != 'MRP' OR BO.MASTSCHED != 'Y' THEN
      IF BO.COMP_QTY > 0 THEN
         BO_PQX := 'Q';
      ELSE
         BO_PQX := 'N';
      END IF;

      /*   9279soln
      IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND MY_MPS_TYPE = 'CUR' THEN
         BO_MPS_TYPE := 'CPO';
      ELSE
         BO_MPS_TYPE := MY_MPS_TYPE;
      END IF;
      */

      IF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND MY_MPS_TYPE = 'CUR' THEN
        BO_MPS_TYPE := 'CPO';
      ELSIF MY_MODULE = 'MPS' AND BO.PLANNED = 'Y' AND MY_MPS_TYPE = 'SIM' THEN
        BO_MPS_TYPE := 'SPO';
      ELSE
        BO_MPS_TYPE := MY_MPS_TYPE;
      END IF;

      --MRD 835
      BEGIN
        SELECT my_as_of_date + demfence + 1
              , planning_by_entity
          INTO v_def_dem_fence
              , v_by_entity --PRD 1134
          FROM net_hdr a
          WHERE  (a.ccn = my_ccn)
          AND  (a.mps_type = my_mps_type)
          AND (a.mrp_cycle_id = my_cycle)
          AND (a.item  = bo.comp_item)
          AND (a.revision = bo.comp_rev);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          v_def_dem_fence := TO_DATE(1,'j');
          v_by_entity := ' ';
      END;

      v_dem_fence := v_def_dem_fence;
      --IF  g_by_entity != 'Y' THEN
      IF  g_component_is_entity != 'Y' THEN   -- PRD 1134
        g_mas_loc := ' ';
        v_wc := ' ';
        v_location := ' ';
      ELSE
        BEGIN
          -- SELECT planning_by_entity INTO v_by_entity PRD 1134 already done above
          -- FROM itccnadd a
          --WHERE a.ccn = my_ccn AND a.item = bo.comp_item AND a.revision = bo.comp_rev;

          IF v_by_entity = 'Y' THEN
            g_mas_loc := v_save_mas_loc;
            v_wc := p_wc;
            v_location := v_save_location;

            BEGIN
              SELECT a.mas_loc_type, my_as_of_date + demfence + 1
                INTO v_mas_loc_type,v_dem_fence
                FROM mrenthdr a
                WHERE  (a.ccn = my_ccn)
                AND  (a.mps_type = my_mps_type)
                AND (a.mrp_cycle_id = my_cycle)
                AND (a.mrp_llc_hdr = '999')
                AND  (mas_loc = g_mas_loc)
                AND (a.item    = bo.comp_item)
                AND (a.revision = bo.comp_rev);
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                v_mas_loc_type := 'S';
                v_dem_fence    := v_def_dem_fence;
              END;
            ELSE
              g_mas_loc := ' ';
              v_wc := ' ';
              v_location := ' ';
            END IF;
         END;
      END IF;

      --IF g_ml_planning_attributes = 'Y' THEN -- PRD 32517 bug fix 06/09
      IF g_ml_attrib_or_entity = 'Y' THEN   --22227soln
        g_mas_loc := v_save_mas_loc ;
        v_wc := p_wc;
        v_location := v_save_location;
      END IF;


      INSERT INTO net_det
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
             ,ORD_QTY
             ,DUE_ADATE
             ,NEXT_ASSEM
             ,NEXT_ASSEM_REVISION
             ,CPO_AUTO_CONV_TYPE
             ,MAS_LOC
             ,WC
             ,LOCATION
             ,MAS_LOC_TYPE
             ,DUE_TIME
             ,SUB_BOM_USEQ
             ,SUB_PRIORITY_ASC
             ,ALLOW_SUBSTITUTE
             ,user_alpha1
             )
      VALUES (MY_CCN
             ,BO_MPS_TYPE
             ,MY_CYCLE
             ,'999'
             ,LPAD(TO_CHAR(BO.LLC) ,3,'0')
             ,BO.COMP_ITEM
             ,BO.COMP_REV
             ,NEXT_DET_SEQ
             ,BO_DUE_DATE
             ,BO_PQX
             ,'CPO'
             ,B_CPO_REF
             ,B_CPO_REF_LINE
             ,BO.BO_QTY
             ,(TO_CHAR(BO_DUE_DATE, 'j') - G_PROIV_DATE_OFFSET)
             ,MY_ITEM
             ,MY_REVISION
             ,' '
             ,G_MAS_LOC
             ,V_WC
             ,V_LOCATION
             ,V_MAS_LOC_TYPE
             ,NVL(BO_DUE_TIME, '000000')
             ,BO.BOM_USEQ
             ,'Y'
             ,G_PARENT_ALLOW_SUB
             ,DECODE(RTRIM(g_budget_group),NULL,g_mps_budget_group,g_budget_group)
             ) ; -- PRD 1026

      --IF (BO_MPS_TYPE != 'CPO') AND
      IF (BO_MPS_TYPE not in ('CPO','SPO') ) AND ((MY_FOR_DEM = 'Y' AND BO_DUE_DATE >= v_dem_fence) OR (BO.BO_QTY < 0)) THEN --MRD 835 dem fence
         BEGIN
            ON_ORD_QTY := 0;
            REQ_QTY    := 0;
            IF BO.BO_QTY < 0 THEN
               -- ON_ORD_QTY := (0 - BO.BO_QTY);
               NULL;
            ELSE
               REQ_QTY := BO.BO_QTY;
            END IF;
            UPDATE net_hdr SET
               MRP_REM_REQ_QTY   = MRP_REM_REQ_QTY + REQ_QTY
            WHERE (CCN = MY_CCN) AND  (MPS_TYPE = MY_MPS_TYPE)
               AND(MRP_CYCLE_ID = MY_CYCLE) AND (MRP_LLC_HDR = LPAD(TO_CHAR(BO.LLC),3,'0'))
               AND (ITEM = BO.COMP_ITEM) AND (REVISION = BO.COMP_REV);
         EXCEPTION
            WHEN NO_DATA_FOUND THEN NULL;
         END;
      END IF;
    END IF;
  END LOOP;
  g_mas_loc := v_save_mas_loc;
  commit ;           --19799soln
END MREXPLU_PROC_BOM;

/*
*********************************************
 CALCULATE DUE DATE FOR COMPONENT
  BASED ON START DATE OF PARENT CPO
 AND LEAD TIMES
*********************************************
*/
-- PRD 1026 Major changes
FUNCTION COMP_DUE_DATE1(L_START_DATE net_det.START_DATE%TYPE,L_LTO bom.LTO%TYPE) RETURN DATE
IS
TEMP_CAL_DATE      DATE;
BEGIN
IF CHECK_NULL(L_START_DATE) THEN
    RETURN g_low_date;
END IF;
TEMP_CAL_DATE := Cal_Date(MY_CCN,L_START_DATE,NVL(L_LTO,0),MY_WRKD_TYPE);
RETURN(TEMP_CAL_DATE);
END COMP_DUE_DATE1;
PROCEDURE comp_due_date(p_start_date net_det.start_date%TYPE,p_lto bom.lto%TYPE,
        p_out_date OUT date, p_out_time OUT VARCHAR2,
        p_start_time VARCHAR2 DEFAULT g_low_time, p_pick_lt itccnadd.mfg_pick_lt%TYPE DEFAULT 0,
        p_pick_in_hrs VARCHAR2 DEFAULT ' ') is
    BEGIN
      IF  check_null(p_start_date) THEN
        p_out_date := g_low_date;
        p_out_time := g_low_time;
      ELSE
        u_cal_lt(my_ccn, g_defa_wc, my_wrkd_type, p_start_date, p_start_time, p_out_date, p_out_time,
          p_lto,' ', -p_pick_lt, p_pick_in_hrs, 0, ' ',0,' ',g_plus,g_cal);
      END IF;
      IF g_plan_at_hour != 'Y' THEN
        p_out_time := null;
      END IF;
END comp_due_date;
---- PRD 1026 END major changes
/*
********************************************************
   EXPLODE PRO HIER FOR CPO FOR A CONFIGURED ITEM
********************************************************
*/
PROCEDURE MREXPLU_CF_PROC( P_START_DATE net_det.START_DATE%TYPE,
                           P_CPO_QTY  net_det.ORD_QTY%TYPE,
                           P_CPO_REF  net_det.REFERENCE%TYPE,
                           P_CPO_REF_LINE net_det.REF_LINE%TYPE,
                           p_start_time VARCHAR2 DEFAULT g_low_time)
IS
/* ********** DECLARE A RECORD FOR item_ccn ************ */
PRAGMA autonomous_transaction;                --19799soln
TYPE ITM_REC_TYPE IS RECORD
  (MASTSCHED    item_ccn.MASTSCHED%TYPE,
   PLANNED      item_ccn.PLANNED%TYPE,
   LLC          item_ccn.LLC%TYPE);
CF_NOT_DONE        CHAR;
CHILD_LLC          S_CFMLLC.NEW_LLC%TYPE;
S_MODEL           PRO_HIER.MODEL_ID%TYPE;
S_FEATURE          PRO_HIER.FEATURE_ID%TYPE;
TEMP_MODEL       PRO_HIER.MODEL_ID%TYPE;
TEMP_FEATURE     PRO_HIER.FEATURE_ID%TYPE;
TEMP_IDENT       S_CFMLLC.SLC_IDENT%TYPE;
TEMP_PLAN_PCT     PRO_HIER.PLAN_PCT%TYPE;
TEMP_QTY         net_det.ORD_QTY%TYPE;
BO_MPS_TYPE        net_det.MPS_TYPE%TYPE;
BO_DUE_DATE       net_det.DUE_DATE%TYPE;
ON_ORD_QTY        net_hdr.MRP_REM_ON_ORD_QTY%TYPE;
REQ_QTY           net_hdr.MRP_REM_REQ_QTY%TYPE;
ITM_REC            ITM_REC_TYPE;
bo_due_time       net_det.due_time%TYPE; -- PRD 1026
/* **********  CSO CURSOR ************** */
CURSOR CF_CUR IS SELECT NEW_LLC,TYPE_,SLC_MODEL_ID,SLC_IDENT,QTY
FROM S_CFMLLC
WHERE (TERM = MY_TERM) AND (SLC_LC = 'C')
ORDER BY SLC_LLC,SLC_FEATURE_ID,SLC_USEQ,SLC_IDENT,SLC_IDENT_REV,SLC_MODEL_ID
FOR UPDATE;
/* **************** PRO HIER CURSOR ******* */
CURSOR PRO_HIER_CUR(P_MODEL PRO_HIER.MODEL_ID%TYPE,P_FEATURE PRO_HIER.FEATURE_ID%TYPE)
IS SELECT PLAN_PCT,PLANNING_QTY,COMP_SHRINK_PCT,TYPE_,MODEL_ID,COMP_MODEL_ID,FEATURE_ID,
          COMP_FEATURE_ID,PRO_HIER_USEQ,OPTION_ID,OPTION_REV,LTO
FROM PRO_HIER
WHERE
(CCN = MY_CCN) AND (CON_GRP_ID = MY_ITEM) AND (CON_GRP_REV = MY_REVISION) AND
(MODEL_ID = P_MODEL) AND (FEATURE_ID = P_FEATURE) AND (PLANNING_QTY != 0) AND
(PLAN_PCT!= 0)
ORDER BY OPTION_ID,OPTION_REV,PRO_HIER_USEQ;
BEGIN
DELETE S_CFMLLC WHERE TERM = MY_TERM;
INSERT INTO S_CFMLLC
 (TERM,SLC_LC,SLC_LLC,SLC_FEATURE_ID,SLC_USEQ,
 SLC_IDENT,SLC_IDENT_REV,SLC_MODEL_ID,TYPE_,NEW_LLC,QTY)
VALUES
 (MY_TERM,'C','000',' ',' ',' ',' ',' ','G',0,P_CPO_QTY);
CF_NOT_DONE := 'Y';
WHILE CF_NOT_DONE = 'Y' LOOP
   CF_NOT_DONE := ' ';
   FOR CFI IN CF_CUR LOOP
/* ******* IF SOMETHING ADDED TO SOLUTION SET THEN EXIT AND RECREATE THE SOULTION SET ****** */
       IF CF_NOT_DONE = 'Y' THEN
           EXIT;
        END IF;
        CHILD_LLC := CFI.NEW_LLC + 1;
       IF CFI.TYPE_ = 'M' THEN
           S_MODEL := CFI.SLC_IDENT;
           S_FEATURE := ' ';
       END IF;
       IF CFI.TYPE_ = 'F' THEN
           S_MODEL := CFI.SLC_MODEL_ID;
            S_FEATURE := CFI.SLC_IDENT;
       END IF;
       IF CFI.TYPE_ = 'G' THEN
           S_MODEL := ' ';
           S_FEATURE := ' ';
       END IF;
       FOR PR IN PRO_HIER_CUR(S_MODEL,S_FEATURE) LOOP
            IF PR.PLAN_PCT = 0 THEN
               TEMP_PLAN_PCT := 1;
           ELSE
                TEMP_PLAN_PCT := ROUND(PR.PLAN_PCT / 100,4);
            END IF;
           TEMP_QTY := (CFI.QTY * PR.PLANNING_QTY * TEMP_PLAN_PCT) /
                       (1 - (PR.COMP_SHRINK_PCT / 100));
           TEMP_QTY := ROUND(TEMP_QTY,4);
            IF PR.TYPE_ = 'M' OR PR.TYPE_ = 'F' THEN
                IF PR.TYPE_ = 'M' THEN
                    TEMP_MODEL := PR.MODEL_ID;
                    TEMP_FEATURE := ' ';
                    TEMP_IDENT := PR.COMP_MODEL_ID;
               ELSE
                    TEMP_MODEL :=  PR.MODEL_ID;
                   TEMP_FEATURE := PR.FEATURE_ID;
                    TEMP_IDENT := PR.COMP_FEATURE_ID;
               END IF;
               UPDATE S_CFMLLC SET QTY = QTY + TEMP_QTY
                WHERE (TERM = MY_TERM) AND (SLC_LC = 'C') AND
                     (SLC_LLC = LPAD(CHILD_LLC,3,'0')) AND
                     (SLC_FEATURE_ID = TEMP_FEATURE) AND
                     (SLC_USEQ = PR.PRO_HIER_USEQ) AND
                     (SLC_IDENT = TEMP_IDENT) AND (SLC_IDENT_REV = ' ') AND
                      (SLC_MODEL_ID = TEMP_MODEL);
                IF SQL%NOTFOUND THEN
                    INSERT INTO S_CFMLLC
                      (TERM,SLC_LC,SLC_LLC,SLC_FEATURE_ID,SLC_USEQ,
                     SLC_IDENT,SLC_IDENT_REV,SLC_MODEL_ID,TYPE_,NEW_LLC,QTY)
                   VALUES
                      (MY_TERM,'C',LPAD(CHILD_LLC,3,'0'),TEMP_FEATURE,
                      PR.PRO_HIER_USEQ,TEMP_IDENT,' ',TEMP_MODEL,PR.TYPE_,CHILD_LLC,
                      TEMP_QTY);
                END IF;
/* ************ SET THE FLAG THAT INDICATES THAT SOLUTION SET NEEDS TO BE RECREATED *********** */
               CF_NOT_DONE := 'Y';
           END IF;
           IF PR.TYPE_ = 'O' THEN
                SELECT MASTSCHED,PLANNED,LLC INTO ITM_REC FROM item_ccn
               WHERE (CCN = MY_CCN) AND (ITEM = PR.OPTION_ID) AND
                      (REVISION = PR.OPTION_REV);
               IF (ITM_REC.MASTSCHED = 'Y' OR ITM_REC.PLANNED = 'Y') AND
                  (NOT(MY_MODULE = 'MPS' AND ITM_REC.PLANNED = 'Y' AND
--                  MY_MPS_TYPE != 'CUR')) THEN         9729soln
                  MY_MPS_TYPE not in ('CUR','SIM'))) THEN
                      --BO_DUE_DATE := COMP_DUE_DATE(P_START_DATE,PR.LTO); -- PRD 1026
                      comp_due_date(p_start_date, pr.lto, bo_due_date, bo_due_time,
                        p_start_time,my_mfg_pick_lt,my_mfg_pick_lt_in_hrs);
                      IF MY_MODULE != 'MRP' OR ITM_REC.MASTSCHED != 'Y' THEN
                          --MY_LAST_NET_SEQ := MY_LAST_NET_SEQ + 1;
                         IF MY_MODULE = 'MPS' AND ITM_REC.PLANNED = 'Y' AND MY_MPS_TYPE = 'CUR'  THEN
                            BO_MPS_TYPE := 'CPO';
                         ELSIF MY_MODULE = 'MPS' AND ITM_REC.PLANNED  = 'Y' AND MY_MPS_TYPE = 'SIM' THEN
                            BO_MPS_TYPE := 'SPO';
                         ELSE
                            BO_MPS_TYPE := MY_MPS_TYPE;
                         END IF;

                         INSERT INTO net_det (CCN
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
                                              ,ORD_QTY
                                              ,DUE_ADATE
                                              ,NEXT_ASSEM
                                              ,NEXT_ASSEM_REVISION
                                              , due_time) -- PRD 1026
                                       VALUES
                                            (MY_CCN
                                            ,BO_MPS_TYPE
                                            ,MY_CYCLE
                                            ,'999'
                                            ,LPAD(TO_CHAR(ITM_REC.LLC),3,'0')
                                            ,PR.OPTION_ID
                                            ,PR.OPTION_REV
                                            ,LPAD(TO_CHAR(NET_DET_SEQ.NEXTVAL),g_seq_len)
                                            ,BO_DUE_DATE
                                            ,'Q'
                                            ,'CPO'
                                            ,P_CPO_REF
                                            ,P_CPO_REF_LINE
                                            ,TEMP_QTY
                                            ,(TO_CHAR(BO_DUE_DATE,'j') - g_proiv_date_offset)
                                            ,MY_ITEM
                                            ,MY_REVISION
                                            ,nvl(bo_due_time,'000000')); -- PRD 1026
--                          IF (BO_MPS_TYPE != 'CPO') AND                  9279soln
                          IF (BO_MPS_TYPE not in ('CPO','SPO')) AND
                            ((MY_FOR_DEM = 'Y' AND BO_DUE_DATE >= MY_DEM_FENCE) OR (TEMP_QTY < 0)) THEN
                              BEGIN
                               ON_ORD_QTY := 0;
                                REQ_QTY    := 0;
                                IF TEMP_QTY < 0 THEN
                                    -- ON_ORD_QTY := (0 - TEMP_QTY);
                                                        NULL;
                               ELSE
                                    REQ_QTY := TEMP_QTY;
                                END IF;
                               UPDATE net_hdr SET
                                 MRP_REM_REQ_QTY   = MRP_REM_REQ_QTY + REQ_QTY
                               WHERE
                                   (CCN = MY_CCN) AND
                                  (MPS_TYPE = MY_MPS_TYPE) AND
                                  (MRP_CYCLE_ID = MY_CYCLE) AND
                                 (MRP_LLC_HDR = LPAD(TO_CHAR(ITM_REC.LLC),3,'0')) AND
                                  (ITEM = PR.OPTION_ID) AND
                                 (REVISION = PR.OPTION_REV);
                               EXCEPTION
                                 WHEN NO_DATA_FOUND THEN NULL;
                             END;
                          END IF;
                     END IF;
               END IF;
           END IF;
       END LOOP;
       DELETE S_CFMLLC WHERE CURRENT OF CF_CUR;
    END LOOP;
END LOOP;
commit ;              --19799soln
END MREXPLU_CF_PROC;
/*
***********************************************************************
 CHECK NULL DATES. DATES EQUAL TO CHESS BASE DATE ARE TREATED AS NULL
************************************************************************
*/
FUNCTION CHECK_NULL(P_DATE DATE) RETURN BOOLEAN
IS
BEGIN
  IF P_DATE IS NULL OR Glovia_To_Number(TO_CHAR(P_DATE,'j')) = MY_BASE_DAY + g_proiv_date_offset THEN
    RETURN(TRUE);
  ELSE
    RETURN(FALSE);
  END IF;
END CHECK_NULL;

FUNCTION MREXPLU_CALADJ(IN_DATE DATE,IN_QTY NUMBER) RETURN DATE
IS
  LV_LT NUMBER;
  OUT_DATE DATE;
BEGIN
  LV_LT := MY_FIX_LT + ROUND(MY_VAR_LT * IN_QTY,2);
  LV_LT := CEIL(LV_LT);
  IF LV_LT > 0 THEN
    LV_LT := LV_LT - 1;
  END IF;

  IF MY_MAKE = 'Y' THEN
    OUT_DATE := Cal_Date(MY_CCN, IN_DATE, -LV_LT, MY_WRKD_TYPE);
  ELSE
    OUT_DATE := IN_DATE - LV_LT;
  END IF;

  RETURN(OUT_DATE);
END MREXPLU_CALADJ;

PROCEDURE set_size(p_cpo_type CHAR, p_cpo_qty   IN OUT net_det.ord_qty%TYPE,
         p_ord_qty net_det.ord_qty%TYPE, p_max_qty net_det.ord_qty%TYPE DEFAULT g_high_qty,
         p_spare_part CHAR DEFAULT ' ' ) IS
BEGIN
 -- ******** CALCULATE CPO QTY *******
   IF p_spare_part = 'Y' THEN
      p_cpo_qty := ROUND(p_ord_qty / s_not_scrap_pct,4);
   ELSE
      -- ***** USE ITEM ORDER QTY POINT AND QTY MULTIPLE ******
      p_cpo_qty := GREATEST(ROUND(p_ord_qty / s_not_scrap_pct,4),my_order_qty);
      IF my_ord_qty_mult != 0 AND MOD(p_cpo_qty , my_ord_qty_mult) != 0 THEN
         p_cpo_qty := ROUND((1 + TRUNC(p_cpo_qty / my_ord_qty_mult)) * my_ord_qty_mult,4);
      END IF;
      IF  p_cpo_type = 'X' THEN
            p_cpo_qty := LEAST(p_cpo_qty,p_max_qty);
      END IF;
  END IF;
END set_size;
FUNCTION check_mas_loc(p_mas_loc VARCHAR2) RETURN BOOLEAN IS
BEGIN
  FOR i IN g_mas_loc_arr.first..g_mas_loc_arr.last
   LOOP
      IF g_mas_loc_arr(i) = p_mas_loc THEN
         RETURN TRUE;
      END IF;
   END LOOP;
   RETURN FALSE;
END check_mas_loc;
--PRD 1026 Major changes

PROCEDURE add_net_det_old(  p_net_det_typ  IN OUT net_det_typ
                          , p_ent_lt NUMBER
                          , p_spare_part CHAR ) --PRD 1121 removed DEFAULT FROM parameters
IS
  --v_lt_in_cal        item_ccn.fix_lt%TYPE;
  --v_lt_in_work       item_ccn.fix_lt%TYPE;
  --v_total_lt         item_ccn.fix_lt%TYPE;
  --v_fix_var_lt       item_ccn.fix_lt%TYPE;
  -- PRD 1026 03/04
  v_lt_in_cal_days        item_ccn.fix_lt%TYPE;--PRD 1023 renamed
  v_lt_in_work_days       item_ccn.fix_lt%TYPE;
  --v_total_lt_days         item_ccn.fix_lt%TYPE; seems redundant
  v_fix_var_lt_days       item_ccn.fix_lt%TYPE;
  --
  year_error1        EXCEPTION;
  year_error2        EXCEPTION;
  PRAGMA EXCEPTION_INIT(year_error1,-01854);
  PRAGMA EXCEPTION_INIT(year_error2,-01841);
  v_start_date      DATE;
  v_dock_del_date   DATE;
  v_has_excp        CHAR;
  v_exp_type        mrp_exc.type_%TYPE;
  v_mrp_date        DATE;
  p_cpo_qty         net_det.ord_qty%TYPE;
  p_cpo_date        DATE;
  v_src_ml          mas_loc.mas_loc%TYPE;
  --PRD 1026 03/04
  v_start_time      net_det.due_time%TYPE;
  v_dock_del_time   net_det.due_time%TYPE;
  p_cpo_time        net_det.due_time%TYPE;
  v_lt_in_cal_hrs        item_ccn.fix_lt%TYPE;
  v_lt_in_work_hrs       item_ccn.fix_lt%TYPE;
  v_fix_var_lt_hrs       item_ccn.fix_lt%TYPE;

BEGIN
  /*
  p_cpo_qty  := p_net_det_typ.ord_qty;
  p_cpo_date := p_net_det_typ.due_date;

  BEGIN
    v_lt_in_cal := 0;
    v_lt_in_work := 0;
    v_fix_var_lt := 0;
    IF (p_ent_lt > 0)  THEN
       v_fix_var_lt := p_ent_lt;
    ELSE
       v_fix_var_lt := my_fix_lt + ROUND(my_var_lt * p_cpo_qty,2);
    END IF;

    IF my_make = 'Y'   THEN
      v_lt_in_work := my_sub_lt + v_fix_var_lt;
      v_total_lt := v_lt_in_work;
    ELSE
      v_lt_in_cal :=  v_fix_var_lt;
      v_lt_in_work := my_sub_lt;
      v_total_lt := v_lt_in_work + v_lt_in_cal;
    END IF;

    IF TRUNC(v_lt_in_work) != v_lt_in_work THEN
         v_lt_in_work := TRUNC(v_lt_in_work) + 1;
    END IF;
    IF TRUNC(v_lt_in_cal) != v_lt_in_cal THEN
      v_lt_in_cal := TRUNC(v_lt_in_cal) + 1;
    END IF;

    IF my_make = 'Y' THEN
      IF v_lt_in_work > 0 THEN
        v_lt_in_work := v_lt_in_work - 1;
      END IF;
    ELSE

      IF (v_lt_in_work > 0 AND v_lt_in_cal <= 0 ) OR  (v_lt_in_work > 0 AND v_lt_in_cal > 0) THEN
        v_lt_in_work := v_lt_in_work - 1;
      ELSE
        IF v_lt_in_cal > 0 THEN
          v_lt_in_cal := v_lt_in_cal - 1 ;
        END IF ;
      END IF;
    END IF;

    IF p_net_det_typ.cpo_type = 'F' THEN
      v_lt_in_cal := p_ent_lt ;

      IF v_lt_in_cal > 0 THEN
        v_lt_in_cal := v_lt_in_cal - 1 ;
      END IF;

      v_dock_del_date := Cal_Date(my_ccn,p_cpo_date,- my_dts_lt,my_wrkd_type);
      v_start_date    := Cal_Date(g_source_ccn,(v_dock_del_date - v_lt_in_cal),0,my_wrkd_type);
    ELSE
      v_dock_del_date := Cal_Date(my_ccn,p_cpo_date,- my_dts_lt,my_wrkd_type);
      v_start_date    := Cal_Date(my_ccn,v_dock_del_date,- v_lt_in_work,my_wrkd_type) - v_lt_in_cal;
    END IF;

    IF p_net_det_typ.cpo_type = 'D' THEN
      v_start_date := p_cpo_date;
      v_dock_del_date := p_cpo_date;
    END IF;
  EXCEPTION
      WHEN VALUE_ERROR OR year_error1 OR year_error2 THEN
         Smp_Package.exception_procedure(Glovia.mrp_lt_error || ' ' || my_item || '/' || my_revision || '/' ||
            ROUND(my_var_lt * p_cpo_qty,0));
  END;
  IF v_dock_del_date < g_low_date THEN
    v_dock_del_date := NULL;
  END IF;
  IF v_start_date < g_low_date THEN
    v_start_date := NULL;
  END IF;
  p_net_det_typ.start_date := v_start_date;
  p_net_det_typ.dock_del_date := v_dock_del_date;
  Old code
  */

  --- New code copied FROM CTIM environment
  p_cpo_qty  := p_net_det_typ.ord_qty;
  p_cpo_date := p_net_det_typ.due_date;
  p_cpo_time := nvl(trim(p_net_det_typ.due_time), g_low_time);

  BEGIN
    v_lt_in_cal_days  := 0;
    v_lt_in_work_days := 0;
    v_fix_var_lt_days := 0;
    v_lt_in_cal_hrs   := 0;
    v_lt_in_work_hrs  := 0;
    v_fix_var_lt_hrs  := 0;
    --Major changes in this portion
    msg(' Lead times read:fix:'||my_fix_lt||':var:'||my_var_lt||':dts days:'||my_dts_lt_days||':hrs:'||my_dts_lt_hrs||':',2001);

    IF p_net_det_typ.cpo_type = 'X' THEN
      IF (p_ent_lt > 0)  THEN
        v_fix_var_lt_days := p_ent_lt;
      ELSE
        IF my_fix_lt_in_hrs = 'Y' THEN
          v_fix_var_lt_hrs := my_fix_lt;
        ELSE
          v_fix_var_lt_days := my_fix_lt;
        END IF;

        IF my_var_lt_in_hrs = 'Y' THEN
          v_fix_var_lt_hrs := v_fix_var_lt_hrs +  round(my_var_lt * p_cpo_qty,2);
        ELSE
          v_fix_var_lt_days := v_fix_var_lt_days +  round(my_var_lt * p_cpo_qty,2);
        END IF;
      END IF;

      msg('Total LT:'||v_fix_var_lt_hrs||':fix:'||my_fix_lt||':var:'||my_var_lt||':qty:'||p_cpo_qty,2002);

      IF my_make = 'Y'   THEN
        v_lt_in_work_days := my_sub_lt_days + v_fix_var_lt_days;
        v_lt_in_work_hrs  := my_sub_lt_hrs + v_fix_var_lt_hrs;
      ELSE
        -- 2009/10/22 CR)TAKEUCHI DEL - SATRT
        --v_lt_in_cal_days :=  v_fix_var_lt_days;
        --v_lt_in_work_days := my_sub_lt_days;
        --v_lt_in_cal_hrs :=  v_fix_var_lt_hrs;
        --v_lt_in_work_hrs := my_sub_lt_hrs;
        -- 2009/10/22 CR)TAKEUCHI DEL - END

        -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
        v_lt_in_work_days := my_sub_lt_days + v_fix_var_lt_days;
        v_lt_in_work_hrs := my_sub_lt_hrs + v_fix_var_lt_hrs;
        v_lt_in_cal_days :=  0;
        v_lt_in_cal_hrs :=  0;
        -- 2009/10/22 CR)TAKEUCHI ADD - END
      END IF;
    END IF;

    IF p_net_det_typ.cpo_type = 'F' THEN
      v_lt_in_cal_days := p_ent_lt ;
      v_dock_del_date := p_cpo_date;
      v_dock_del_time := p_cpo_time;

      u_cal_lt(my_ccn,
               g_defa_wc,
               my_wrkd_type,
               p_cpo_date,
               p_cpo_time,
               v_dock_del_date,
               v_dock_del_time,
               my_dts_lt_days,
               ' ',
               my_dts_lt_hrs,
               'Y',
               0,
               ' ',
               0,
               ' ',
               g_minus,
               g_cal);-- calculate dock

      u_cal_lt(my_ccn,
               g_defa_wc,
               my_wrkd_type,
               v_dock_del_date,
               v_dock_del_time,
               v_start_date,
               v_start_time,
               v_lt_in_cal_days,
               ' ',
               v_lt_in_cal_hrs,
               'Y',
               0,
               ' ',
               0,
               ' ',
               g_minus,
               g_no_cal);

    ELSIF p_net_det_typ.cpo_type = 'X' THEN

      msg('lead times:dts:days:'||my_dts_lt_days||':hrs:'||my_dts_lt_hrs||
          ':v_lt work:days:'||v_lt_in_work_days||':hrs:'||v_lt_in_work_hrs||
          ':v_lt cal:days:' ||v_lt_in_cal_days ||':hrs:'||v_lt_in_cal_hrs ||':',2001);

      u_cal_lt(my_ccn
              ,g_defa_wc
              ,my_wrkd_type
              ,p_cpo_date
              ,p_cpo_time
              ,v_dock_del_date
              ,v_dock_del_time
              ,my_dts_lt_days
              ,' '
              ,my_dts_lt_hrs
              , 'Y'
              , 0
              , ' '
              ,0
              ,' '
              ,g_minus,g_cal);-- calculate dock

      u_cal_lt(my_ccn
              , g_defa_wc
              , my_wrkd_type
              ,v_dock_del_date
              ,v_dock_del_time
              ,v_start_date
              ,v_start_time
              ,v_lt_in_work_days
              , ' '
              , v_lt_in_work_hrs
              , 'Y'
              , 0
              , ' '
              , 0
              ,' '
              ,g_minus
              ,g_cal);-- calculate start

      u_cal_lt(my_ccn
              ,g_defa_wc
              ,my_wrkd_type
              ,v_start_date
              ,v_start_time
              ,v_start_date
              ,v_start_time
              ,v_lt_in_cal_days
              ,' '
              ,v_lt_in_cal_hrs
              ,'Y'
              ,0
              ,' '
              ,0
              ,' '
              ,g_minus
              ,g_no_cal);-- start again ignore closed days

      msg('start:date:'||v_start_date||':time:'||v_start_time||'Dock:date:'|| v_dock_del_date||':time:'||v_dock_del_time||':',2002);
    ELSE -- 'D'
      v_start_date := p_cpo_date;
      v_start_time := p_cpo_time;
      v_dock_del_date := p_cpo_date;
      v_dock_del_time := p_cpo_time;
    END IF;
  EXCEPTION
    WHEN value_error or year_error1 or year_error2 THEN
      smp_package.exception_procedure(glovia.mrp_lt_error || ' ' || my_item || '/' || my_revision || '/' || round(my_var_lt * p_cpo_qty,0));
  END;

  IF v_dock_del_date < g_low_date THEN
    v_dock_del_date := null;
    v_dock_del_time := null;
  END IF;

  IF v_start_date < g_low_date THEN
    v_start_date := null;
    v_start_time := null;
  END IF;

  p_net_det_typ.start_date     := v_start_date;
  p_net_det_typ.dock_del_date  := v_dock_del_date;
  msg('G_plan_at_hour:'||g_plan_at_hour||':',1001);

  IF g_plan_at_hour = 'Y' THEN
    p_net_det_typ.start_time     := v_start_time;
    p_net_det_typ.dock_del_time  := v_dock_del_time;
    --p_net_det_typ.due_time       := v_start_time;
  ELSE
    p_net_det_typ.start_time     := g_low_time;
    p_net_det_typ.dock_del_time  := g_low_time;
    p_net_det_typ.due_time       := g_low_time;
  END IF;

  msg('cpo due date:'||p_net_det_typ.due_date||':time:'||p_net_det_typ.due_time||
       ':dock date:'||p_net_det_typ.dock_del_date||':time:'||p_net_det_typ.dock_del_time||
        ':start date:'||p_net_det_typ.start_date||':time:'||p_net_det_typ.start_time, 2001);

    INSERT INTO net_det(ccn
                      ,mps_type
                      ,mrp_cycle_id
                      , mrp_llc_hdr
                      , mrp_llc
                      ,item
                      ,revision
                      ,mrp_net_seq
                      ,due_date
                      ,pqx
                      ,source
                      ,reference
                      ,ref_line
                      ,ord_qty
                      ,dock_del_date
                      ,due_adate
                      ,start_date
                      ,move_flag
                      ,next_assem
                      ,mas_loc
                      ,order_type
                      ,pegged
                      ,location
                      ,cpo_auto_conv_type
                      ,net_avail_qty
                      ,ent_net_avail_qty
                      ,wc
                      ,source_ccn
                      ,source_mas_loc
                      ,mat_supply
                      ,not_convertible  -- PRD 1134
                      ,due_time
                      ,start_time
                      ,dock_del_time
                      ,order_date
                      ,order_time

                      -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                      ,user_alpha1
                      -- 2009/10/22 CR)TAKEUCHI ADD - END

                      ) -- PRD 1026
              VALUES (my_ccn
                      ,my_mps_type
                      ,my_cycle
                      ,'999'
                      ,my_llc
                      ,my_item
                      ,my_revision
                      ,next_det_seq
                      ,p_net_det_typ.due_date
                      ,DECODE(p_net_det_typ.cpo_type,'D','Q','X')
                      ,'CPO'
                      ,DECODE(p_net_det_typ.cpo_type,'D',p_net_det_typ.reference||' ENT REP','F',p_net_det_typ.reference||' REP',p_net_det_typ.reference)
                      ,p_net_det_typ.ref_line
                      ,p_cpo_qty
                      ,p_net_det_typ.dock_del_date
                      ,TO_CHAR(p_net_det_typ.due_date,'j') - g_proiv_date_offset
                      ,p_net_det_typ.start_date
                      ,' '
                      ,p_net_det_typ.next_assem
                      ,DECODE(g_ml_attrib_or_entity,'Y',g_mas_loc,' ') -- PRD 32517
                      ,p_net_det_typ.order_type
                      ,p_net_det_typ.pegged
                      ,p_net_det_typ.location
                      ,DECODE(p_net_det_typ.cpo_type,'X',my_item_cpo_type,p_net_det_typ.cpo_type)
                      ,0
                      ,NVL(p_net_det_typ.ent_net_avail_qty,0)
                      ,p_net_det_typ.wc
                      ,g_source_ccn
                      ,g_source_ml
                      ,my_mat_supply
                      ,decode(p_net_det_typ.cpo_type,'X',g_create_mre_exc,g_4_null) -- PRD 1134
                      ,nvl(p_net_det_typ.due_time,g_low_time)
                      ,nvl(p_net_det_typ.start_time,g_low_time) -- PRD 1026
                      ,nvl(p_net_det_typ.dock_del_time,g_low_time)
                      ,nvl(p_net_det_typ.start_date,g_low_date)
                      ,nvl(p_net_det_typ.start_time,g_low_time)
                      -- 2009/10/22 CR)TAKEUCHI ADD - SATRT
                      --,DECODE(RTRIM(g_budget_group), NULL,g_mps_budget_group,g_budget_group)
                      ,g_budget_group
                      -- 2009/10/22 CR)TAKEUCHI ADD - END
                      )
         RETURNING ROWID,mrp_net_seq INTO p_net_det_typ.row_id,p_net_det_typ.mrp_net_seq ;

  IF  p_net_det_typ.cpo_type = 'F' AND check_mas_loc(g_source_ml) THEN

    v_src_ml := g_source_ml;

    IF g_source_ccn = my_ccn THEN
      g_xfr_date :=   p_net_det_typ.start_date;

      INSERT INTO net_det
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
             ,ORD_QTY
             ,DOCK_DEL_DATE
             ,DUE_ADATE
             ,START_DATE
             ,MOVE_FLAG
             ,NEXT_ASSEM
             ,MAS_LOC
             ,ORDER_TYPE
             ,PEGGED
             ,LOCATION
             ,CPO_AUTO_CONV_TYPE
             ,NET_AVAIL_QTY
             ,ENT_NET_AVAIL_QTY
             ,WC
             ,SOURCE_CCN
             ,SOURCE_MAS_LOC
             ,DUE_TIME
             ,START_TIME
             ,DOCK_DEL_TIME
             ,ORDER_DATE
             ,ORDER_TIME)
       -- PRD 1026
      VALUES (G_SOURCE_CCN
             ,MY_MPS_TYPE
             ,MY_CYCLE
             ,'999'
             ,MY_LLC
             ,MY_ITEM
             ,MY_REVISION
             ,NEXT_DET_SEQ
             ,P_NET_DET_TYP.START_DATE
             ,'Q'
             ,'CPO'
             ,P_NET_DET_TYP.REFERENCE||' REQ'
             ,P_NET_DET_TYP.REF_LINE
             ,P_CPO_QTY
             ,P_NET_DET_TYP.START_DATE
             ,TO_CHAR(P_NET_DET_TYP.START_DATE, 'j') - G_PROIV_DATE_OFFSET
             ,P_NET_DET_TYP.START_DATE
             ,' '
             ,P_NET_DET_TYP.NEXT_ASSEM
             ,G_SOURCE_ML
             ,P_NET_DET_TYP.ORDER_TYPE
             ,P_NET_DET_TYP.PEGGED
             ,' '
             ,DECODE(P_NET_DET_TYP.CPO_TYPE, 'X', MY_ITEM_CPO_TYPE, P_NET_DET_TYP.CPO_TYPE)
             ,P_NET_DET_TYP.ORD_QTY
             ,0
             ,P_NET_DET_TYP.WC
             ,MY_CCN
             ,G_MAS_LOC
             ,P_NET_DET_TYP.DUE_TIME
             ,P_NET_DET_TYP.START_TIME
             ,P_NET_DET_TYP.DOCK_DEL_TIME
             ,P_NET_DET_TYP.START_DATE
             ,P_NET_DET_TYP.START_TIME )
               RETURNING ROWID ,MRP_NET_SEQ INTO P_NET_DET_TYP.ROW_ID ,P_NET_DET_TYP.MRP_NET_SEQ ;

      INSERT INTO S_NETDET
             (CCN
             ,MPS_TYPE
             ,MRP_CYCLE_ID
             ,MAS_LOC
             ,ITEM
             ,REVISION
             ,MRP_NET_SEQ
             ,DUE_DATE
             ,PQX
             ,SOURCE
             ,ORD_QTY
             ,DOCK_DEL_DATE
             ,REFERENCE
             ,REF_LINE
             ,MOVE_FLAG
             ,ORDER_TYPE)
      VALUES (MY_CCN
             ,MY_MPS_TYPE
             ,MY_CYCLE
             ,G_SOURCE_ML
             ,MY_ITEM
             ,MY_REVISION
             ,NET_DET_SEQ.NEXTVAL
             ,P_NET_DET_TYP.START_DATE
             ,'Q'
             ,P_NET_DET_TYP.SOURCE
             ,P_NET_DET_TYP.ORD_QTY
             ,P_NET_DET_TYP.START_DATE
             ,'CPO X'||P_NET_DET_TYP.MRP_NET_SEQ
             ,P_NET_DET_TYP.REF_LINE
             ,' '
             ,P_NET_DET_TYP.ORDER_TYPE) ;
    END IF;
  END IF;

  IF p_net_det_typ.cpo_type = 'D' THEN
    GOTO d_exit;
  END IF;

  -- ************** CREATE PLAN,PILT EXCEPTION AND CREATE CNV_CPO FOR CPO CONVERSION ********
  v_has_excp := 'N';

  IF (my_phantom = 'Y' AND my_spare != 'Y') OR p_spare_part = 'Y' OR
      (NOT(check_null(p_net_det_typ.start_date)) AND (p_net_det_typ.start_date >= (my_review_date + my_ordpol_days))) THEN
         NULL;
  ELSE
    IF gv_past_due_exc = 'Y' AND v_start_date BETWEEN gv_past_due_date AND my_as_of_date - 1 THEN

      v_has_excp := 'N';

      ins_excp(p_net_det_typ.due_date,'PAST',p_net_det_typ.ord_qty,p_net_det_typ.mas_loc,p_new_date=>p_net_det_typ.start_date,
            p_ord_no=>p_net_det_typ.reference, p_source=>p_net_det_typ.source,p_ord_line=>p_net_det_typ.ref_line,
            p_ord_type=>my_order_type,p_dock_date=>p_net_det_typ.dock_del_date,p_src_ccn=>g_source_ccn,p_src_ml=>g_source_ml,
            p_order_del_num=>p_net_det_typ.order_del_num); --prd1113
    END IF;

    IF my_plan_exc = 'Y' THEN
      v_has_excp := 'Y';

      IF CHECK_NULL(v_start_date) OR v_start_date < MY_AS_OF_DATE THEN
        v_exp_type := 'PILT';
      ELSE
        v_exp_type := 'PLAN';
      END IF;

      ins_excp(p_net_det_typ.due_date,v_exp_type,p_net_det_typ.ord_qty,p_net_det_typ.mas_loc,p_new_date=>p_net_det_typ.start_date,
            p_ord_no=>p_net_det_typ.reference, p_source=>p_net_det_typ.source,p_ord_line=>p_net_det_typ.ref_line,
            p_ord_type=>my_order_type,p_dock_date=>p_net_det_typ.dock_del_date,p_wc=>p_net_det_typ.wc,
            p_src_ccn=>g_source_ccn,p_src_ml=>g_source_ml,p_order_del_num=>p_net_det_typ.order_del_num ); --prd1113
    END IF;
  END IF;
  IF   g_cpo_conv_type = ' ' OR (my_phantom = 'Y' AND my_spare != 'Y') OR p_spare_part = 'Y' OR
      my_cost_method = 'CON' OR (g_cpo_conv_type != 'C' AND v_has_excp != 'Y') OR my_plan_exc <> 'Y'  THEN
    NULL;
  ELSE
    BEGIN
      INSERT INTO cnv_cpo (ccn,mps_type,mrp_cycle_id,cpo_auto_conv_type,item,revision, mrp_conv_thru_days,mrp_llc)
      VALUES (my_ccn,my_mps_type,my_cycle,DECODE(p_net_det_typ.cpo_type,'X',my_item_cpo_type,p_net_det_typ.cpo_type),
                  my_item,my_revision, my_rev_time + my_ordpol_days,my_llc);
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN
        NULL;
    END;
  END IF;
  --********************* CALL TO EXPLODE CPO ********************
  IF p_net_det_typ.cpo_type = 'X' THEN
    --- PRD 1134 NOAL( No Allocation) EXCEPTION AND no bom explosion
    IF g_create_mre_exc = 'Y' THEN
        ins_excp(p_net_det_typ.due_date,'NOAL',p_net_det_typ.ord_qty,p_net_det_typ.mas_loc,
          p_new_date=>p_net_det_typ.start_date, p_ord_no=>p_net_det_typ.reference,
          p_source=>p_net_det_typ.source,p_ord_line=>p_net_det_typ.ref_line,
          p_ord_type=>my_order_type,p_dock_date=>p_net_det_typ.dock_del_date,p_src_ccn=>g_source_ccn,
          p_src_ml=>g_source_ml,p_order_del_num=>p_net_det_typ.order_del_num);
          goto d_exit;
    END IF;

    -- END PRD 1134
    my_due_time  := p_net_det_typ.dock_del_time;

    v_start_date := mrexplu_caladj(p_net_det_typ.dock_del_date,p_cpo_qty);

    IF my_cost_method = 'CON' THEN
      mrexplu_cf_proc(p_net_det_typ.start_date,p_cpo_qty,p_net_det_typ.reference,p_net_det_typ.ref_line);
    ELSE
      g_mas_loc := p_net_det_typ.mas_loc;
      IF (my_make = 'Y' OR my_mat_supply = 'Y') THEN -- AND g_extra_excp = ' ' THEN --judy

        mrexplu_proc_bom(p_net_det_typ.start_date,p_cpo_qty,p_net_det_typ.reference,p_net_det_typ.ref_line,

        p_net_det_typ.wc,my_mat_supply,p_start_time=>p_net_det_typ.start_time);

      END IF;

    END IF;

  END IF;
  <<d_exit>>
  g_cpo_added  := TRUE;

END add_net_det_old ;


-- PRD 1121
-- old add_net_det renamed add_net_det_old AND is called FROM here
PROCEDURE add_net_det(p_net_det_typ  IN OUT net_det_typ
                    , p_ent_lt NUMBER DEFAULT 0
                    , p_spare_part CHAR DEFAULT ' ')
IS
  v_bal_ord_qty    net_det.ord_qty%TYPE := p_net_det_typ.ord_qty;
  v_on_ord_qty     net_det.ord_qty%TYPE := 0;
  v_cycle_ord_qty  net_det.ord_qty%TYPE := 0;
  v_max_cpo_qty    net_det.ord_qty%TYPE := g_high_qty;-- large value
BEGIN
  IF (p_net_det_typ.cpo_type = 'X'  OR p_net_det_typ.cpo_type = 'F') THEN
      v_max_cpo_qty := g_max_cpo_qty;
  END IF;
  msg('in add_net_det max cpo qty:'||v_max_cpo_qty,908);

  WHILE v_bal_ord_qty > 0 LOOP

    v_cycle_ord_qty := LEAST(v_bal_ord_qty,v_max_cpo_qty);

    msg('will create qty:'||v_cycle_ord_qty,908);

    p_net_det_typ.ord_qty := v_cycle_ord_qty;

    add_net_det_old(p_net_det_typ,p_ent_lt,p_spare_part);

    v_bal_ord_qty := v_bal_ord_qty - p_net_det_typ.ord_qty ;

    v_on_ord_qty  := v_on_ord_qty  + p_net_det_typ.ord_qty;
  END LOOP;

  p_net_det_typ.ord_qty := v_on_ord_qty;

END add_net_det;
/*
************************************************************
      PROCEDURE TO ADD CPO AND EXPLODE bom
************************************************************
*/
-- PRD 1134 changes to this PROCEDURE
PROCEDURE mrexplu_add_cpo( p_spare_part           CHAR
                          ,p_del_qty              net_det.ord_qty%TYPE
                          ,p_ord_qty              net_det.ord_qty%TYPE
                          ,p_cpo_date             net_det.due_date%TYPE
                          ,p_cpo_ref              net_det.reference%TYPE
                          ,p_cpo_ref_line         net_det.ref_line%TYPE
                          ,p_cpo_source           net_det.source%TYPE
                          ,p_cpo_qty      IN OUT  net_det.ord_qty%TYPE
                          ,p_cpo_type             CHAR
                          ,p_ent_avail_qty        NUMBER DEFAULT 0
                          ,p_new_row         OUT  net_det_typ
                          ,p_cpo_time             VARCHAR2 DEFAULT g_low_time  )
IS
  CURSOR item_alc_cur
  IS
    SELECT A.ALLOCATION_PCT
          ,A.SOURCE_CCN
          ,A.SOURCE_MAS_LOC
          ,NVL(B.XFR_LT, 0) XFR_LT
      FROM item_alc A
          ,mrexfrin B
     WHERE A.CCN = MY_CCN
       AND A.ITEM = MY_ITEM
       AND A.REVISION = MY_REVISION
       AND A.TARGET_MAS_LOC = G_MAS_LOC
       AND A.CCN = B.CCN
       AND A.TARGET_MAS_LOC = B.MAS_LOC
       AND A.SOURCE_CCN = B.SOURCE_CCN
       AND A.SOURCE_MAS_LOC = B.SOURCE_MAS_LOC;

  CURSOR cur_mrent(p_date DATE)
  IS
    SELECT A.WC
          ,A.ALLOCATION_PCT
          ,DECODE(A.MAX_QTY, 0, G_HIGH_QTY, A.MAX_QTY) MAX_QTY
          ,NVL(A.LEAD_TIME, 0) LEAD_TIME
          ,A.LOTSIZE
          ,A.PRIORITY
          ,B.TYPE_ IN_OUT
          ,B.LOCATION
      FROM mrentalc A
          ,mrentity B
     WHERE A.CCN = MY_CCN
       AND A.ITEM = MY_ITEM
       AND A.REVISION = MY_REVISION
       AND A.MAS_LOC = G_MAS_LOC
       AND A.MRENTALC_EFFBEG_DATE = P_DATE
       AND A.CCN = B.CCN
       AND A.WC = B.WC
       AND A.MAS_LOC = B.MAS_LOC
     ORDER BY PRIORITY;

  CURSOR  cur_mrent1( p_date DATE)
  IS
    SELECT MRENTALC_EFFBEG_DATE EFF_DATE
          ,COUNT(*) V_ROWS
      FROM mrentalc
     WHERE CCN = MY_CCN
       AND ITEM = MY_ITEM
       AND REVISION = MY_REVISION
       AND MAS_LOC = G_MAS_LOC
       AND MRENTALC_EFFBEG_DATE <= P_DATE
     GROUP BY MRENTALC_EFFBEG_DATE
     ORDER BY MRENTALC_EFFBEG_DATE DESC;

  v_lt                 item_ccn.fix_lt%TYPE;
  v_net_row            net_det_typ ;
  v_create_qty         net_det.ord_qty%TYPE;
  v_total_created_qty  net_det.ord_qty%TYPE := 0;
  v_bal_qty            net_det.ord_qty%TYPE := 0;
  v_ord_qty            net_det.ord_qty%TYPE := 0;
  v_save_issue_mult    my_ord_qty_mult%TYPE := my_ord_qty_mult;
  v_save_cpo_type      net_det.cpo_auto_conv_type%TYPE := my_item_cpo_type;
  v_save_mat_supply    my_mat_supply%TYPE := my_mat_supply;
  v_save_ml            g_mas_loc%TYPE := g_mas_loc;
  v_wc                 wc.wc%TYPE;
  v_eff_date           DATE;
  v_count              PLS_INTEGER;
  v_max_qty            net_det.ord_qty%TYPE ;
  v_idx                PLS_INTEGER;


  PROCEDURE call_add_net_det
  IS
  BEGIN
    set_size(p_cpo_type, v_create_qty, v_ord_qty, v_max_qty, p_spare_part) ;
    v_net_row.ord_qty      := v_create_qty;
    v_net_row.wc           := v_wc;
    v_net_row.due_date     := p_cpo_date;
    ---  v_create_qty := round(v_create_qty * s_not_scrap_pct,4);
    add_net_det(v_net_row,v_lt,p_spare_part);  --16779soln
    v_total_created_qty := v_total_created_qty + v_create_qty;
    msg('in Call_add_net:total_created:'||v_total_created_qty||':this time:'||v_create_qty,908);
  END call_add_net_det;

BEGIN
  NULL;
  v_net_row.reference      := p_cpo_ref;
  v_net_row.ref_line       := p_cpo_ref_line;
  v_net_row.order_type     := ' ';
  v_net_row.pegged         := ' ';
  v_net_row.cpo_type       := p_cpo_type;
  v_net_row.next_assem     := ' ';
  v_net_row.move_flag      := ' ';
  v_net_row.due_date       := p_cpo_date;
  v_net_row.mas_loc        := g_mas_loc;
  v_net_row.location       := ' ';
  v_net_row.pqx            := 'X';
  v_net_row.source         := p_cpo_source;
  v_net_row.wc             := ' ';
  v_net_row.ord_qty        := p_cpo_qty;
  v_bal_qty                := p_cpo_qty;
  v_total_created_qty      := 0 ;
  g_create_mre_exc := g_4_null; -- PRD 1134
  --PRD 1026
  v_net_row.due_time       := p_cpo_time;
  my_lt_in_hrs             := ' '; -- assume it is in days AND change it IF required for X TYPE CPO

  IF p_cpo_type = 'D' THEN
    v_net_row.location       := g_location;
    v_net_row.ent_net_avail_qty  := p_ent_avail_qty + p_cpo_qty ;
    add_net_det(v_net_row  ) ;
    p_cpo_qty := v_net_row.ord_qty;
    v_net_row.pqx := 'Q';
    p_new_row     := v_net_row;
  ELSIF  p_cpo_type = 'F' THEN

    SELECT COUNT(*) INTO v_count
    FROM item_alc a
    WHERE a.item = my_item AND a.revision = my_revision AND a.target_mas_loc = g_mas_loc;

    FOR i IN item_alc_cur LOOP
      IF v_total_created_qty >= p_cpo_qty THEN
         EXIT;
      END IF;
      IF v_count = 1 THEN
         v_ord_qty := p_cpo_qty - v_total_created_qty;
      ELSE
         v_ord_qty := ROUND(p_cpo_qty * i.allocation_pct * .01 ,4);
      END IF;
      v_max_qty := v_ord_qty;
      v_create_qty := v_ord_qty;
      g_source_ccn := i.source_ccn;
      g_source_ml := i.source_mas_loc;
      v_lt := i.xfr_lt;
      call_add_net_det;
      v_count := v_count - 1;
    END LOOP;

    p_cpo_qty := v_total_created_qty;
    g_source_ccn := ' ';
    g_source_ml  := ' ';

  ELSIF p_cpo_type = 'X' THEN -- PRD 1134 impact starts

    g_source_ccn := ' ';
    g_source_ml  := ' ';
    v_bal_qty    := p_cpo_qty;
    v_count      := 0;
    --IF ( g_by_entity != 'Y') OR (my_phantom = 'Y') THEN
    IF  (my_phantom = 'Y') -- PRD 1134
        OR ( g_ml_planning_attributes != 'Y' AND g_by_entity != 'Y') THEN
      GOTO no_data;
    END IF;

    /*FOR i IN cur_mrent1(p_cpo_date) PRD 1134 more efficent code same result
    LOOP
      v_eff_date := i.eff_date;
      v_count  := i.v_rows;
      EXIT;
    END LOOP; */

    BEGIN
      SELECT eff_date  , v_rows INTO v_eff_date, v_count
      FROM(
      SELECT   mrentalc_effbeg_date eff_date,COUNT(*) v_rows
      FROM  mrentalc
      WHERE ccn = my_ccn AND item = my_item AND   revision = my_revision
        AND mas_loc = g_mas_loc AND  mrentalc_effbeg_date <= p_cpo_date
      GROUP BY mrentalc_effbeg_date
      ORDER BY mrentalc_effbeg_date DESC)
      WHERE ROWNUM < 2;
    EXCEPTION
      WHEN no_data_found THEN
        v_count := 0 ;
        v_wc    := g_4_null;
        IF (g_mre_exc = 'Y'  ) AND  (g_component_is_entity = 'Y' ) THEN
          IF ( g_ml_planning_attributes = 'Y' or g_by_entity = 'Y') THEN
            g_create_mre_exc := 'Y';
          END IF;
        END IF;
        GOTO no_data;
    END ;

    -- PRD 1134 rest of logic should be OK
    FOR i IN cur_mrent(v_eff_date) LOOP
      EXIT WHEN (p_cpo_qty - v_total_created_qty ) <= 0;

      v_net_row.location := ' ';
      IF v_count = 1 THEN
         v_ord_qty := p_cpo_qty - v_total_created_qty;
         v_max_qty := g_high_qty;
      ELSIF i.allocation_pct = 0 THEN
         v_ord_qty := p_cpo_qty - v_total_created_qty;
         v_max_qty := i.max_qty;
      ELSE

        v_ord_qty := .01 * i.allocation_pct * v_bal_qty;
        v_max_qty := i.max_qty;
      END IF;

      v_create_qty := v_ord_qty ;
      my_ord_qty_mult := i.lotsize;

      -- PRD 1134
      IF g_component_is_entity = 'Y' or g_by_entity = 'Y' THEN
        v_wc := i.wc;
      ELSE
        v_wc := g_4_null;
      END IF;

      v_lt := i.lead_time;

      IF my_make = 'Y'  THEN
        IF i.in_out = 'O' THEN
          --my_item_cpo_type := 'Q';  22305soln
          SELECT decode(v_save_cpo_type,' ',' ','Q') INTO my_item_cpo_type FROM dual ;

          my_mat_supply := 'Y';
        ELSIF  i.in_out = 'I' THEN
          my_item_cpo_type := v_save_cpo_type;
          my_mat_supply := ' ';
        END IF;
      ELSE
        g_location := ' ';
        my_item_cpo_type := v_save_cpo_type;
        my_mat_supply := v_save_mat_supply;
      END IF;

      call_add_net_det;

      IF i.allocation_pct = 0  OR v_count = 1 THEN
        v_bal_qty := v_bal_qty - v_create_qty;
      END IF;
      v_count := v_count - 1;
    END LOOP;

    <<no_data>>
    v_ord_qty := p_cpo_qty - v_total_created_qty;
    IF v_ord_qty > 0 THEN

      v_max_qty := g_high_qty;
      --IF my_phantom = 'Y' THEN   23731soln
      IF p_spare_part = 'Y' THEN
        v_wc := g_wc;
        my_item_cpo_type := ' ';
      ELSE
        v_wc := ' ';
      END IF;
      v_lt := 0;
      call_add_net_det;

    END IF;
    p_cpo_qty := v_total_created_qty;

  END IF;
  my_ord_qty_mult := v_save_issue_mult;
  my_item_cpo_type := v_save_cpo_type;
  my_mat_supply := v_save_mat_supply;
  g_mas_loc  := v_save_ml;
  g_source_ml := ' ';
  g_source_ccn := ' ';

END  mrexplu_add_cpo;

FUNCTION next_det_seq  RETURN VARCHAR2
IS
  my_last_net_seq net_det.mrp_net_seq%TYPE;
BEGIN
  SELECT LPAD(net_det_seq.NEXTVAL,g_seq_len)  INTO my_last_net_seq FROM dual ;
  RETURN my_last_net_seq;
EXCEPTION
  WHEN OTHERS THEN
  Smp_Package.exception_procedure(Glovia.net_seq || my_last_net_seq || SQLERRM ) ;
END next_det_seq ;

END C_B0505Q;
/
show errors
