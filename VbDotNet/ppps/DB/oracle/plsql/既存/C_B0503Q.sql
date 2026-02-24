-- Last Modified by J S Cheema for PRD 1026 ---  Substitutes  -- Feb 2006
--Last modified 6/6/97
/* Modified by J S Cheema. Search for JSC */
/*
******************************************
        PACKAGE SPECIFICATIONS
******************************************
*/
CREATE OR REPLACE PACKAGE C_B0503Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   :
  概要   : (MRGEN2Uをカスタマイズ)
  名前   : C_B0503Q
  履歴   :
    2009-12-10  CR)TAKEUCHI  新規作成
*******************************************************************************/

  PROCEDURE MRGEN2U_CYC(
    P_CCN           NET_DET.CCN%TYPE,
    P_MPS_TYPE      NET_DET.MPS_TYPE%TYPE,
    P_CYCLE         NET_DET.MRP_CYCLE_ID%TYPE,
    P_PROCESS_ID    S_RPCOM.PROCESS_ID%TYPE
   );
PROCEDURE MRGEN2U_LOC;
PROCEDURE MRGEN2U_WO;
PROCEDURE MRGEN2U_ADD_HDR_COMP(KEY_HDR VARCHAR2,KEY_ITEM VARCHAR2,
                              KEY_REV VARCHAR2,ORDQTY NUMBER,DUEDATE DATE);
PROCEDURE MRGEN2U_FPO;
PROCEDURE MRGEN2U_RP;
FUNCTION BOM_DUE_DATE(CALSTDATE DATE,LTODAYS NUMBER) RETURN DATE;
END C_B0503Q;
/
show errors
/*
***********************************************
     PACKAGE BODY
***********************************************
*/
CREATE OR REPLACE PACKAGE BODY C_B0503Q AS
/*  ************** DECLARE GLOBAL VARIABLES *************** */
--JSC
MY_NET_PROC_NO   NUMBER := 1 ;
MY_TOT_PROC          NUMBER ;
PROIV_NULL CHAR(1) := ' ' ;


MY_CCN            CCN.CCN%TYPE;
MY_MPS_TYPE      NET_DET.MPS_TYPE%TYPE;
MY_CYCLE          NET_DET.MRP_CYCLE_ID%TYPE;
MY_MAS_LOC        NET_DET.MAS_LOC%TYPE;
MY_LAST_NET_SEQ  NET_HDR.MRP_LAST_NET_SEQ%TYPE;
MY_PLAN_THRU_DATE DATE;
MY_WRKD_TYPE     WRK_CALD.WRKD_TYPE%TYPE;
MY_MODULE         VARCHAR2(3);
GV_RESV_FLAG    CHAR;
GV_RESV_QTY             NUMBER;
MY_PROCESS_ID   S_RPCOM.PROCESS_ID%TYPE;
GV_PEGGED_FLAG  CHAR;
MY_CREATE_PEG_EXC       CHAR;
MY_CPO_FOR_INCR     MRP_CYC.CPO_FOR_INCR%TYPE := ' ';
g_extra_pegged_demand_qty  number := 0;
--PRD 1026
my_due_time       net_det.start_time%type;
g_plan_at_hour    mrp_cyc.plan_at_hour%type;
g_sub_bom_useq              net_det.sub_bom_useq%type;
g_net_det_allow_substitute  net_det.allow_substitute%type;
g_sub_priority_asc          net_det.sub_priority_asc%type;
g_cyc_substitute            mrp_cyc.cyc_net_substitute%type;
g_low_time          net_det.start_time%type := '000000';
/*
***********************************
*          MAIN PROCEDURE          *
***********************************
*/
PROCEDURE MRGEN2U_CYC(
  P_CCN             NET_DET.CCN%TYPE,
  P_MPS_TYPE        NET_DET.MPS_TYPE%TYPE,
  P_CYCLE           NET_DET.MRP_CYCLE_ID%TYPE,
  P_PROCESS_ID    S_RPCOM.PROCESS_ID%TYPE
  )
IS
  S_PLAN_HOR            MRP_CYC.PLAN_HOR%TYPE;
  S_PLAN_THRU_HORIZON   MRP_CYC.PLAN_THRU_HORIZON%TYPE;
  S_AS_OF               MRP_CYC.AS_OF_DATE%TYPE;
BEGIN

  --JSC
  BEGIN
    SELECT NUM_PROC INTO MY_TOT_PROC
    FROM MRP_NPRO
    WHERE MRP_NPRO_NULL_KEY = PROIV_NULL ;

    IF MY_TOT_PROC IS NULL OR MY_TOT_PROC = 0 THEN
      RAISE_APPLICATION_ERROR(-20001, glovia.zero_proc ) ;
    END IF ;

  EXCEPTION
    WHEN OTHERS THEN
      RAISE_APPLICATION_ERROR(-20001, glovia.zero_proc ) ;
  END ;

  GV_PEGGED_FLAG := ' ';
  MY_CCN         := P_CCN;
  MY_MPS_TYPE  := P_MPS_TYPE;
  MY_CYCLE      := P_CYCLE;
  MY_PROCESS_ID := P_PROCESS_ID;

  IF MY_MPS_TYPE = ' ' THEN
    MY_MODULE     := 'MRP';
    MY_WRKD_TYPE  := 'CUR';
  ELSE
    MY_MODULE     := 'MPS';
    MY_WRKD_TYPE  := MY_MPS_TYPE;
  END IF;

  SELECT AS_OF_DATE,PLAN_HOR,PLAN_THRU_HORIZON,NVL(PEG_EXC,'N'),
    nvl(cpo_for_incr,' '),cyc_net_substitute  -- PRD 1026
  INTO S_AS_OF,S_PLAN_HOR,S_PLAN_THRU_HORIZON,MY_CREATE_PEG_EXC,
    MY_CPO_FOR_INCR,g_cyc_substitute          -- PRD 1026
  FROM MRP_CYC
  WHERE (CCN = MY_CCN) AND (MPS_TYPE = MY_MPS_TYPE) AND
       (MRP_CYCLE_ID = MY_CYCLE);
  IF S_PLAN_THRU_HORIZON = 'Y' THEN
    MY_PLAN_THRU_DATE := S_AS_OF + S_PLAN_HOR - 1;
  ELSE
    MY_PLAN_THRU_DATE := TO_DATE('10-14-2073','MM-DD-YYYY');
  END IF;

  /* CALL TO PROCESS NSD ORDERS */
  MRGEN2U_LOC;

END MRGEN2U_CYC;

/*******************************************
        PROCESS NSD ORDERS
*******************************************/
PROCEDURE MRGEN2U_LOC
IS
  CURSOR MRP_LOC_CUR IS
    SELECT *
    FROM MRP_LOC
    WHERE (CCN = MY_CCN)
      AND (MPS_TYPE = MY_MPS_TYPE)
      AND (MRP_CYCLE_ID = MY_CYCLE)
    ORDER BY MAS_LOC;
BEGIN

  FOR LOC_REC IN MRP_LOC_CUR LOOP
    MY_MAS_LOC := LOC_REC.MAS_LOC;
    IF LOC_REC.MRP_REPL_WO = 'Y' THEN
      MRGEN2U_WO;
    END IF;
    IF LOC_REC.MRP_REPL_FPO = 'Y' THEN
      MRGEN2U_FPO;
    END IF;
    IF LOC_REC.MRP_REPL_REP = 'Y' THEN
      MRGEN2U_RP;
    END IF;
  END LOOP;
END MRGEN2U_LOC;

/*******************************************
      PROCESS NSD WORK ORDERS
*******************************************/


PROCEDURE MRGEN2U_WO IS
S_PQX       NET_DET.PQX%TYPE;
S_DUE_DATE NET_DET.DUE_DATE%TYPE;
--PRD 1026
v_date_set    varchar2(1);
CURSOR PWOMRP_CUR(p_date_set varchar2 ) IS
    SELECT  PWO.WO_NUM,PWO.WO_LINE,
        nvl(decode(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date,
            '3', a.firm_inv_start_date,'4',a.prom_inv_start_date,
            a.reqd_inv_start_date),a.reqd_inv_start_date) start_date,
        nvl(trim(decode(p_date_set,'1',a.reqd_inv_start_time, '2',a.plan_inv_start_time,
            '3', a.firm_inv_start_time,'4',a.prom_inv_start_time,
            a.reqd_inv_start_time)),a.reqd_inv_start_time) start_time,
        WO.BOM_USED,PWO.ITEM,PWO.REVISION,
        decode(nvl(wo.comp_sub_method,' '),' ',' ','Y') allow_substitute --PRD 1026
        ,NVL(wo.line_subpr_asc,'Y')  subpr_asc --PRD 1026
        FROM P_WOMRP PWO,WO, woadd a
        WHERE
        (PWO.CCN = MY_CCN)                  AND
        (PWO.MAS_LOC = MY_MAS_LOC)          AND
        (PWO.ITEM LIKE '\%')                AND
        (WO.CCN = PWO.CCN)                  AND (wo.ccn = a.ccn)         and
        (WO.MAS_LOC = PWO.MAS_LOC)          AND (wo.mas_loc = a.mas_loc) and
        (WO.WO_NUM = PWO.WO_NUM)            AND (wo.wo_num = a.wo_num)   and
        (WO.WO_LINE = PWO.WO_LINE)          AND (wo.wo_line = a.wo_line) and
        (WO.MFG_CLOSE_DATE IS NULL)         AND
        (WO.NETTABLE = 'Y')                 AND
        (NVL(WO.PRP,'N') != 'Y')                AND
        ((WO.ORD_QTY - WO.SCRAP_QTY - WO.COMPLETE_QTY) > 0) AND
        ((decode(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date,
            '3', a.firm_inv_start_date,'4',a.prom_inv_start_date,
            a.reqd_inv_start_date) IS NULL)
        OR (decode(p_date_set,'1',a.reqd_inv_start_date, '2',a.plan_inv_start_date,
            '3', a.firm_inv_start_date,'4',a.prom_inv_start_date,
             a.reqd_inv_start_date) <= MY_PLAN_THRU_DATE))
                     ORDER BY WO.WO_NUM,WO.WO_LINE ;

/**************************************
      WO BOM CURSOR
***************************************/
CURSOR WOBOM_CUR(WBWO_NUM VARCHAR2,WBWO_LINE VARCHAR2) IS
       SELECT   WOB.ITEM,WOB.REVISION,(WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) WOB_FINAL_QTY,
               WOB.BOM_LTO,WOB.WO_BOM_USEQ,ITM.MASTSCHED,ITM.LLC,ITM.STOCK_UM
       FROM WO_BOM WOB,ITEM_CCN ITM
       WHERE
        (WOB.CCN = MY_CCN)                AND
       (WOB.MAS_LOC = MY_MAS_LOC)        AND
       (WOB.WO_NUM = WBWO_NUM)           AND
       (WOB.WO_LINE = WBWO_LINE)         AND
       (WOB.REQD_QTY <> 0)               AND
       (WOB.ALT_COMP = ' ')              AND
       ((WOB.REQD_QTY > 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) > 0)) OR
       (WOB.REQD_QTY < 0 AND ((WOB.REQD_QTY - WOB.ISSUE_QTY - WOB.COMMIT_QTY) < 0)) )     AND
       (ITM.CCN = WOB.CCN)               AND
       (ITM.ITEM = WOB.ITEM)             AND
       (ITM.REVISION = WOB.REVISION)     AND
       (NVL(WOB.PRP,'N') != 'Y')                   AND
       (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y') OR
         ( MY_MODULE <> 'MPS' AND ITM.MASTSCHED = 'Y') OR  (MY_MPS_TYPE = 'CPO' ))
         ORDER BY WOB.ITEM,WOB.REVISION,WOB.WO_BOM_USEQ ;
BEGIN
begin
  select decode(nvl(material_date_set, '1'),' ',1,material_date_set) into v_date_set
  from pln_type b
  where  b.ccn = my_ccn and b.mas_loc = my_mas_loc and b.pln_type_ord_type = 'WO' ;
exception
  when no_data_found then
    v_date_set := 1;
end;
FOR PWO IN PWOMRP_CUR(v_date_set)
 LOOP
-- PRD 1026 subpr_asc is in wo and not in wo_bhdr
   if g_cyc_substitute = 'Y' and pwo.allow_substitute = 'Y' then
      g_net_det_allow_substitute := pwo.allow_substitute ;
      g_sub_priority_asc :=  pwo.subpr_asc ;
   ELSE
      g_net_det_allow_substitute := ' ';
      g_sub_bom_useq             := ' ';
      g_sub_priority_asc         := ' ';
   END IF;
   IF PWO.BOM_USED = 'W' THEN
        FOR WB IN WOBOM_CUR(PWO.WO_NUM,PWO.WO_LINE) LOOP
                U_RESCOM('WOB',MY_CCN,MY_MAS_LOC,PWO.WO_NUM,PWO.WO_LINE,WB.WO_BOM_USEQ,GV_RESV_FLAG,GV_RESV_QTY);
                WB.WOB_FINAL_QTY := WB.WOB_FINAL_QTY - GV_RESV_QTY;
            IF (MY_MODULE != 'MRP' OR WB.MASTSCHED != 'Y') AND (WB.WOB_FINAL_QTY != 0) THEN
               IF WB.WOB_FINAL_QTY > 0 THEN
                    S_PQX := 'Q' ;
                ELSE
                    S_PQX := 'N';
               END IF;
               my_due_time:= pwo.start_time;-- PRD 1026
               g_sub_bom_useq             := wb.wo_bom_useq;
               S_DUE_DATE := BOM_DUE_DATE(PWO.START_DATE,WB.BOM_LTO);
               g_extra_pegged_demand_qty := 0;
               MRP_PEG_EXC.MAIN(MY_PROCESS_ID,'WOB',MY_CCN,MY_MPS_TYPE,MY_CYCLE,MY_CCN,MY_MAS_LOC,
                    PWO.WO_NUM,PWO.WO_LINE,WB.WO_BOM_USEQ,WB.WOB_FINAL_QTY,S_DUE_DATE,WB.ITEM,
                    WB.REVISION,MY_CREATE_PEG_EXC,GV_PEGGED_FLAG,MY_NET_PROC_NO,my_cpo_for_incr,
                    g_extra_pegged_demand_qty);
               if nvl(my_cpo_for_incr,' ') = 'Y' and nvl(g_extra_pegged_demand_qty,0) > 0 then
                    WB.WOB_FINAL_QTY := WB.WOB_FINAL_QTY - g_extra_pegged_demand_qty;
               end if;
               /*JSC               MY_LAST_NET_SEQ := MY_LAST_NET_SEQ + 1; */
              SELECT NET_DET_SEQ.NEXTVAL INTO MY_LAST_NET_SEQ FROM DUAL ;
               INSERT INTO NET_DET
                   (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION,MRP_NET_SEQ,DUE_DATE,PQX,
                    SOURCE,REFERENCE,REF_LINE,MAS_LOC,MOVE_FLAG,ORD_QTY,DOCK_DEL_DATE,DUE_ADATE,NEXT_ASSEM,
                   NEXT_ASSEM_REVISION,PEGGED
                   ,due_time,order_date,order_time,allow_substitute,sub_bom_useq, sub_priority_asc) -- PRD 1026
                VALUES
                    (MY_CCN,MY_MPS_TYPE,MY_CYCLE,'999',LPAD(TO_CHAR(WB.LLC),3,'0'),WB.ITEM,WB.REVISION,
                   LPAD(TO_CHAR(MY_LAST_NET_SEQ),10),S_DUE_DATE,S_PQX,
                   'WOB',PWO.WO_NUM,PWO.WO_LINE,MY_MAS_LOC,' ',WB.WOB_FINAL_QTY,NULL,
                    (TO_CHAR(S_DUE_DATE,'j') - 2378496),PWO.ITEM,PWO.REVISION,GV_PEGGED_FLAG
                    ,nvl(my_due_time,g_low_time),s_due_date,nvl(my_due_time,g_low_time) -- PRD 1026
                    ,g_net_det_allow_substitute, g_sub_bom_useq ,g_sub_priority_asc) ; --PRD 1026
                    MRGEN2U_ADD_HDR_COMP(LPAD(TO_CHAR(WB.LLC),3,'0'),WB.ITEM,WB.REVISION,
                                                WB.WOB_FINAL_QTY,S_DUE_DATE);
                   GV_PEGGED_FLAG := ' ';
                 if nvl(g_extra_pegged_demand_qty,0) > 0 and  nvl(my_cpo_for_incr,' ') = 'Y' then
                  SELECT NET_DET_SEQ.NEXTVAL INTO MY_LAST_NET_SEQ FROM DUAL ;
                   S_PQX := 'Q' ;
                  INSERT INTO NET_DET
                   (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION,MRP_NET_SEQ,DUE_DATE,PQX,
                    SOURCE,REFERENCE,REF_LINE,MAS_LOC,MOVE_FLAG,ORD_QTY,DOCK_DEL_DATE,DUE_ADATE,NEXT_ASSEM,
                   NEXT_ASSEM_REVISION,PEGGED)
                 VALUES
                    (MY_CCN,MY_MPS_TYPE,MY_CYCLE,'999',LPAD(TO_CHAR(WB.LLC),3,'0'),WB.ITEM,WB.REVISION,
                   LPAD(TO_CHAR(MY_LAST_NET_SEQ),10),S_DUE_DATE,S_PQX,'WOB',PWO.WO_NUM,PWO.WO_LINE,MY_MAS_LOC,' ',g_extra_pegged_demand_qty,NULL,
                    (TO_CHAR(S_DUE_DATE,'j') - 2378496),PWO.ITEM,PWO.REVISION,GV_PEGGED_FLAG);
                  MRGEN2U_ADD_HDR_COMP(LPAD(TO_CHAR(WB.LLC),3,'0'),WB.ITEM,WB.REVISION, g_extra_pegged_demand_qty,S_DUE_DATE);
                 end if;

            END IF;
       END LOOP;
   END IF;
END LOOP;
END MRGEN2U_WO;

/*
******************************************
   CALCULATE DUE DATE FOR COMPONENT
    BASED ON START DATE OF PARENT AND
   LEAD TIMES
******************************************
*/

FUNCTION BOM_DUE_DATE(CALSTDATE DATE,LTODAYS NUMBER) RETURN DATE IS -- PRD 1026 new function
    TEMP_DATE                    DATE;
    l_add_all varchar2(1):= ' ';
    l_wc constant varchar2(1):= ' ';
    BEGIN
      if ltodays > 0 then
        l_add_all := 'Y';
      end if;
      u_cal_lt(my_ccn, l_wc,my_wrkd_type,calstdate,my_due_time,temp_date,my_due_time,NVL(LTODAYS,0),' ',
              0,' ',0,' ',0, ' ', l_add_all,'Y')  ;
      --TEMP_DATE := CAL_DATE(MY_CCN,CALSTDATE,NVL(LTODAYS,0),MY_WRKD_TYPE);
      if g_plan_at_hour != 'Y' then
        my_due_time := null;
      end if;
RETURN (TEMP_DATE);
END BOM_DUE_DATE;
------------------- PRD 1026 Old Fucntion
/*
FUNCTION BOM_DUE_DATE(CALSTDATE DATE,LTODAYS NUMBER) RETURN DATE IS
TEMP_DATE                    DATE;
BEGIN
TEMP_DATE := CAL_DATE(MY_CCN,CALSTDATE,NVL(LTODAYS,0),MY_WRKD_TYPE);
RETURN (TEMP_DATE);
END BOM_DUE_DATE;
*/

/*
****************************************************
     ADD NET_HDR FOR THE COMPONENT
****************************************************
*/
PROCEDURE MRGEN2U_ADD_HDR_COMP(KEY_HDR VARCHAR2,KEY_ITEM VARCHAR2,
                             KEY_REV VARCHAR2,
                             ORDQTY NUMBER,DUEDATE DATE)
IS
ITM                ITEM_CCN%ROWTYPE;
ON_ORD_QTY         NET_HDR.MRP_REM_ON_ORD_QTY%TYPE;
g_max_cpo_qty        itccnadd.max_cpo_qty%type;
v_sub_demand_qty         net_hdr.mrp_rem_req_qty%type := 0 ; --PRD 1026
v_sub_mov_sup_qty        net_hdr.mrp_rem_req_qty%type := 0 ; --PRD 1026
BEGIN
SELECT *  INTO ITM
FROM ITEM_CCN
WHERE
   (CCN = MY_CCN) AND
   (ITEM = KEY_ITEM) AND
   (REVISION = KEY_REV);
ON_ORD_QTY := 0;

select max_cpo_qty into g_max_cpo_qty from itccnadd
where (CCN = MY_CCN) AND
      (ITEM = KEY_ITEM) AND
      (REVISION = KEY_REV);

/*IF ORDQTY < 0 THEN
  ON_ORD_QTY := (0 - ORDQTY);
END IF;*/
IF NVL(GV_PEGGED_FLAG,'N') = 'Y' THEN
        ON_ORD_QTY := 0;
--PRD 1026
else
  if ordqty < 0 then
    v_sub_mov_sup_qty := abs(ordqty);
  else
    v_sub_demand_qty := ordqty ;
  end if;
END IF;
/* *************** UPDATE NET_HDR ***************** */
UPDATE NET_HDR SET
   ABC = ITM.ABC ,
   ANALYST = ITM.ANALYST ,
   MRP_REM_ON_ORD_QTY = MRP_REM_ON_ORD_QTY + ON_ORD_QTY,
   ORD_QTY = ITM.ORD_QTY,
   ORD_QTY_MULT = ITM.ORD_QTY_MULT,
   ORDPOINT = ITM.ORDPOINT,
   MINSTOCK = ITM.MINSTOCK,
   MAXSTOCK = ITM.MAXSTOCK,
   SAFE_QTY = ITM.SAFE_QTY,
   STOCK_UM = ITM.STOCK_UM,
   AUTOREQ = ITM.AUTOREQ,
   AUTOWO = ITM.AUTOWO,
   EXPENSED = ITM.EXPENSED,
   FINGOOD = ITM.FINGOOD,
   PHANTOM = ITM.PHANTOM,
   MAKE = ITM.MAKE,
   MASTSCHED = ITM.MASTSCHED,
   SPARE = ITM.SPARE,
   PLANNED = ITM.PLANNED,
   DTS_LT = ITM.DTS_LT,
   FIX_LT = ITM.FIX_LT,
   PREP_LT = ITM.PREP_LT,
   PULL_LT = ITM.PULL_LT,
   REQ_LT = ITM.REQ_LT,
   SAFE_LT = ITM.SAFE_LT,
   VAR_LT = ITM.VAR_LT,
   REVIEWCYC = ITM.REVIEWCYC,
   SCRAP_PCT = ITM.SCRAP_PCT,
   DEMFENCE = ITM.DEMFENCE,
   PLANFENCE = ITM.PLANFENCE,
   ORDPOLICY = ITM.ORDPOLICY,
   DELPOLICY = ITM.DELPOLICY,
   AUTO_REP = ITM.AUTO_REP,
   STOCK = ITM.STOCK,
   CONTRACT = ITM.CONTRACT,
   CPO_AUTO_CONV_TYPE = ITM.CPO_AUTO_CONV_TYPE,
   COST_METHOD = ITM.COST_METHOD,
   MAT_SUPPLY = ITM.MAT_SUPPLY,
   max_cpo_qty = nvl(g_max_cpo_qty,0),
   mrp_sub_demand_qty = mrp_sub_demand_qty + v_sub_demand_qty, -- PRD 1026
   mrp_sub_mov_sup_qty = mrp_sub_mov_sup_qty + v_sub_mov_sup_qty -- PRD 1026
WHERE
   (CCN = MY_CCN) AND
   (MPS_TYPE = MY_MPS_TYPE) AND
   (MRP_CYCLE_ID = MY_CYCLE) AND
   (MRP_LLC_HDR = KEY_HDR) AND
   (ITEM = KEY_ITEM) AND
   (REVISION = KEY_REV);
/* ***************** IF NET_HDR NOT FOUND THEN INSERT ***************** */
--JSC INSERT MRP_JITM_PROC_SEQ INTO NET_HDR
IF SQL%NOTFOUND THEN
   INSERT INTO NET_HDR
      (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,ITEM,REVISION,ABC,ANALYST,MRP_REM_ON_ORD_QTY,MRP_REM_REQ_QTY,
      ORD_QTY,ORD_QTY_MULT,ORDPOINT,MINSTOCK,MAXSTOCK,SAFE_QTY,STOCK_UM,AUTOREQ,AUTOWO,EXPENSED,FINGOOD,
      PHANTOM,MAKE,MASTSCHED,SPARE,PLANNED,DTS_LT,FIX_LT,PREP_LT,PULL_LT,REQ_LT,SAFE_LT,VAR_LT,REVIEWCYC,
     SCRAP_PCT,DEMFENCE,PLANFENCE,ORDPOLICY,DELPOLICY,AUTO_REP,STOCK,CONTRACT,CPO_AUTO_CONV_TYPE,COST_METHOD,
        MRP_JITM_PROC_SEQ,MAT_SUPPLY,max_cpo_qty
        ,mrp_sub_demand_qty,mrp_sub_mov_sup_qty) --PRD 1026-2
    VALUES
       (MY_CCN,MY_MPS_TYPE,MY_CYCLE,KEY_HDR,KEY_ITEM,KEY_REV,ITM.ABC,ITM.ANALYST,ON_ORD_QTY,0,ITM.ORD_QTY,
       ITM.ORD_QTY_MULT,ITM.ORDPOINT,ITM.MINSTOCK,ITM.MAXSTOCK,ITM.SAFE_QTY,ITM.STOCK_UM,ITM.AUTOREQ,ITM.AUTOWO,
       ITM.EXPENSED,ITM.FINGOOD,ITM.PHANTOM,ITM.MAKE,ITM.MASTSCHED,ITM.SPARE,ITM.PLANNED,ITM.DTS_LT,ITM.FIX_LT,
      ITM.PREP_LT,ITM.PULL_LT,ITM.REQ_LT,ITM.SAFE_LT,ITM.VAR_LT,ITM.REVIEWCYC,ITM.SCRAP_PCT,ITM.DEMFENCE,
       ITM.PLANFENCE,ITM.ORDPOLICY,ITM.DELPOLICY,ITM.AUTO_REP,ITM.STOCK,ITM.CONTRACT,ITM.CPO_AUTO_CONV_TYPE,
       ITM.COST_METHOD, MY_NET_PROC_NO,ITM.MAT_SUPPLY,g_max_cpo_qty
       ,v_sub_demand_qty, v_sub_mov_sup_qty); -- PRD 1026
--JSC GET NEXT MY_NET_PROC_NO
MY_NET_PROC_NO := MOD(MY_NET_PROC_NO, MY_TOT_PROC) + 1 ;
END IF;
END MRGEN2U_ADD_HDR_COMP;
/*
***********************************
   PROCESS NSD FPOS
***********************************
*/
PROCEDURE MRGEN2U_FPO IS
S_ORD_QTY        NET_DET.ORD_QTY%TYPE;
S_DUE_DATE     NET_DET.DUE_DATE%TYPE;
S_PQX           NET_DET.PQX%TYPE;
v_date_set    varchar2(1); --PRD 1026
CURSOR PFPOMRP_CUR(p_date_set varchar2) IS
      SELECT  PFPO.FPO_NUM,PFPO.FPO_LINE,
          nvl(decode(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,
              '3',a.firm_inv_start_date,'4',a.prom_inv_start_date,
              a.reqd_inv_start_date),a.reqd_inv_start_date) wo_start_date,
          nvl(trim(decode(p_date_set, '1', a.reqd_inv_start_time,'2',a.plan_inv_start_time,
              '3',a.firm_inv_start_time,'4',a.prom_inv_start_time,
              a.reqd_inv_start_time)),a.reqd_inv_start_time) wo_start_time,
          (FPO.ORD_QTY - FPO.CONVERTED_QTY) FPO_FINAL_QTY, FPO.WO_BOM_USED,PFPO.ITEM,PFPO.REVISION,
          decode(nvl(fpo.comp_sub_method,' '),' ',' ','Y') allow_substitute --PRD 1026-2
      FROM P_FPOMRP PFPO,FPO, fpoadd a
      WHERE
        (PFPO.CCN = MY_CCN)                     AND
        (PFPO.MAS_LOC = MY_MAS_LOC)             AND
        (PFPO.ITEM LIKE '\%')                   AND
        (FPO.CCN = PFPO.CCN)                    AND   (fpo.ccn = a.ccn)           and
        (FPO.MAS_LOC = PFPO.MAS_LOC)            AND   (fpo.mas_loc = a.mas_loc)   and
        (FPO.FPO_NUM = PFPO.FPO_NUM)            AND   (fpo.fpo_num = a.fpo_num)   and
        (FPO.FPO_LINE = PFPO.FPO_LINE)          AND   (fpo.fpo_line = a.fpo_line) and
        (FPO.WO_NETTABLE = 'Y')                 AND
        ((FPO.ORD_QTY - FPO.CONVERTED_QTY) > 0) AND
        ((decode(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,
            '3',a.firm_inv_start_date,'4',a.prom_inv_start_date,
            a.reqd_inv_start_date) IS NULL)
          OR (decode(p_date_set, '1', a.reqd_inv_start_date,'2',a.plan_inv_start_date,
            '3',a.firm_inv_start_date,'4',a.prom_inv_start_date,
            a.reqd_inv_start_date) <= MY_PLAN_THRU_DATE))
      ORDER BY FPO.FPO_NUM,FPO.FPO_LINE ;
/*
************************
   FPO BOM CURSOR
************************
*/
CURSOR FPOBOM_CUR(FBFPO_NUM VARCHAR2,FBFPO_LINE VARCHAR2) IS
       SELECT   FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.BOM_COMP_QTY,
               FPOB.BOM_COMP_SHRINK_PCT,FPOB.BOM_LTO,ITM.MASTSCHED,
                ITM.LLC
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
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y') OR
         ( MY_MODULE <> 'MPS' AND ITM.MASTSCHED = 'Y') OR  (MY_MPS_TYPE = 'CPO' ))
         ORDER BY FPOB.BOM_COMP_ITEM,FPOB.BOM_COMP_REV,FPOB.FPO_BOM_USEQ ;
BEGIN

begin -- PRD 1026
  select decode(nvl(material_date_set, '1'),' ',1,material_date_set) into v_date_set
  from pln_type b
  where  b.ccn = my_ccn and b.mas_loc = my_mas_loc and b.pln_type_ord_type = 'WO' ;
exception
  when no_data_found then
    v_date_set := 1;
end;
FOR PFPO IN PFPOMRP_CUR(v_date_set) LOOP
-- PRD 1026-2
    if g_cyc_substitute = 'Y' and pfpo.allow_substitute = 'Y' then
      g_net_det_allow_substitute := pfpo.allow_substitute ;
      begin
        select nvl(subpr_asc,' ') into g_sub_priority_asc
        from fpo_bhdr hdr
        where (my_ccn = hdr.ccn) and (my_mas_loc = hdr.mas_loc) and
          (pfpo.fpo_num = hdr.fpo_num) and (pfpo.fpo_line = hdr.fpo_line);
      exception
        when no_data_found then
          g_sub_priority_asc         := 'Y';
      end;
    else
      g_net_det_allow_substitute := ' ';
      g_sub_bom_useq             := ' ';
      g_sub_priority_asc         := ' ';
    end if;
    IF PFPO.WO_BOM_USED = 'F' THEN
        FOR FPB IN FPOBOM_CUR(PFPO.FPO_NUM,PFPO.FPO_LINE) LOOP
            S_ORD_QTY := ROUND((PFPO.FPO_FINAL_QTY * FPB.BOM_COMP_QTY) /
                                    (1 - (FPB.BOM_COMP_SHRINK_PCT / 100)),4);
           S_DUE_DATE := BOM_DUE_DATE(PFPO.WO_START_DATE,FPB.BOM_LTO);
           IF MY_MODULE != 'MRP' OR FPB.MASTSCHED != 'Y' THEN
                IF S_ORD_QTY > 0 THEN
                   S_PQX := 'Q' ;
                ELSE
                    S_PQX := 'N';
               END IF;
  /*JSC               MY_LAST_NET_SEQ := MY_LAST_NET_SEQ + 1; */
      SELECT NET_DET_SEQ.NEXTVAL INTO MY_LAST_NET_SEQ FROM DUAL ;
               INSERT INTO NET_DET
                   (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION,MRP_NET_SEQ,DUE_DATE,PQX,
                    SOURCE,REFERENCE,REF_LINE,MAS_LOC,MOVE_FLAG,ORD_QTY,DOCK_DEL_DATE,DUE_ADATE,NEXT_ASSEM,
                   NEXT_ASSEM_REVISION
                   ,due_time,order_date,order_time -- PRD 1026
                   ,allow_substitute,sub_bom_useq, sub_priority_asc) -- PRD 1026
                VALUES
                    (MY_CCN,MY_MPS_TYPE,MY_CYCLE,'999',LPAD(TO_CHAR(FPB.LLC),3,'0'),FPB.BOM_COMP_ITEM,
                    FPB.BOM_COMP_REV,LPAD(TO_CHAR(MY_LAST_NET_SEQ),10),S_DUE_DATE,S_PQX,
                    'FPB',PFPO.FPO_NUM,PFPO.FPO_LINE,MY_MAS_LOC,' ',S_ORD_QTY,NULL,
                   (TO_CHAR(S_DUE_DATE,'j') - 2378496),PFPO.ITEM,PFPO.REVISION
                   ,nvl(my_due_time,g_low_time),s_due_date,my_due_time
                   ,g_net_det_allow_substitute, g_sub_bom_useq ,g_sub_priority_asc) ; --PRD 1026
               MRGEN2U_ADD_HDR_COMP(LPAD(TO_CHAR(FPB.LLC),3,'0'),FPB.BOM_COMP_ITEM,FPB.BOM_COMP_REV,
                                    S_ORD_QTY,S_DUE_DATE);
           END IF;
       END LOOP;
   END IF;
END LOOP;
-- PRD 1026-2
g_net_det_allow_substitute := ' ';
g_sub_bom_useq             := ' ';
g_sub_priority_asc         := ' ';
END MRGEN2U_FPO;

/*
******************************************
  PROCESS NSD REPETITIVE SCHEDULES
******************************************
*/
PROCEDURE MRGEN2U_RP IS
  REM_COMPL_QTY    RP.ORD_QTY%TYPE;
  HDR_ORD_QTY     NET_DET.ORD_QTY%TYPE;
  S_ORD_QTY        NET_DET.ORD_QTY%TYPE;
  S_DUE_DATE     NET_DET.DUE_DATE%TYPE;
  S_PQX           NET_DET.PQX%TYPE;
  CURSOR RP_CUR IS
    SELECT  RP_SCHED
          ,SCRAP_QTY
          ,COMPLETE_QTY
          ,BOM_USED
          ,ITEM
          ,REVISION
    FROM RP
    WHERE
    (CCN = MY_CCN)                  AND
    (MAS_LOC = MY_MAS_LOC)          AND
    (ITEM LIKE '\%')                AND
    (MFG_CLOSE_DATE IS NULL)        AND
    (NETTABLE = 'Y')                AND
    (ORD_QTY > (COMPLETE_QTY + SCRAP_QTY))
    ORDER BY RP_SCHED;
/*
*****************************
 SCHEDULE CURSOR
*****************************
*/
CURSOR RP_SCHED_CUR(SCHED VARCHAR2,SITEM RP_SCHED.ITEM%TYPE,SREV RP_SCHED.REVISION%TYPE) IS
 SELECT RP_QTY,RP_START_DATE
 FROM RP_SCHED
 WHERE
 (CCN = MY_CCN) AND
  (MAS_LOC = MY_MAS_LOC)  AND
 (ITEM = SITEM)  AND
 (REVISION = SREV) AND
 (RP_SCHED = SCHED)  AND
 (RP_RC_CODE != 'C') AND
 (RP_START_DATE IS NULL OR RP_START_DATE <= MY_PLAN_THRU_DATE)
 ORDER BY RP_DATE,RP_RC_CODE;
/*
******************************
    RP BOM CURSOR
******************************
*/
CURSOR RPBOM_CUR(BSCHED VARCHAR2,BITEM RP_BOM.ITEM%TYPE,BREV RP_BOM.REVISION%TYPE) IS
       SELECT   RPB.COMP_ITEM,RPB.COMP_REV,RPB.COMP_QTY,
                RPB.COMP_SHRINK_PCT,RPB.LTO,ITM.MASTSCHED,
                ITM.LLC
       FROM RP_BOM RPB,ITEM_CCN ITM
       WHERE
        (RPB.CCN = MY_CCN)                AND
       (RPB.MAS_LOC = MY_MAS_LOC)        AND
       (RPB.RP_SCHED = BSCHED)           AND
       (RPB.ITEM = BITEM)                AND
       (RPB.REVISION = BREV)             AND
       (RPB.COMP_QTY <> 0)               AND
       (RPB.ALT_COMP = ' ')              AND
       (ITM.CCN = RPB.CCN)               AND
       (ITM.ITEM = RPB.COMP_ITEM)             AND
        (ITM.REVISION = RPB.COMP_REV)     AND
        (ITM.MASTSCHED = 'Y' OR ITM.PLANNED = 'Y') AND
        (NOT(MY_MODULE = 'MPS' AND ITM.PLANNED = 'Y') OR
         ( MY_MODULE <> 'MPS' AND ITM.MASTSCHED = 'Y') OR  (MY_MPS_TYPE = 'CPO' ))
         ORDER BY RPB.COMP_ITEM,RPB.COMP_REV,RPB.RP_BOM_USEQ ;
BEGIN

  FOR PRP IN RP_CUR LOOP
    REM_COMPL_QTY      := PRP.COMPLETE_QTY + PRP.SCRAP_QTY;

    FOR SRP IN RP_SCHED_CUR(PRP.RP_SCHED,PRP.ITEM,PRP.REVISION) LOOP
        HDR_ORD_QTY := 0;
       IF REM_COMPL_QTY <= 0 THEN
            HDR_ORD_QTY := SRP.RP_QTY;
        ELSE
            REM_COMPL_QTY := REM_COMPL_QTY - SRP.RP_QTY;
            IF REM_COMPL_QTY < 0 THEN
               HDR_ORD_QTY := (0 - REM_COMPL_QTY);
           END IF;
       END IF;
       IF HDR_ORD_QTY > 0 THEN
         IF PRP.BOM_USED = 'R' THEN
            FOR RPB IN RPBOM_CUR(PRP.RP_SCHED,PRP.ITEM,PRP.REVISION) LOOP
             S_ORD_QTY := ROUND((HDR_ORD_QTY * RPB.COMP_QTY) /
                                    (1 - (RPB.COMP_SHRINK_PCT / 100)),4);
                        S_ORD_QTY := S_ORD_QTY - GV_RESV_QTY;

              S_DUE_DATE := BOM_DUE_DATE(SRP.RP_START_DATE,RPB.LTO);
              IF MY_MODULE != 'MRP' OR RPB.MASTSCHED != 'Y' THEN
                IF S_ORD_QTY > 0 THEN
                   S_PQX := 'Q' ;
                ELSE
                    S_PQX := 'N';
               END IF;
  /*JSC               MY_LAST_NET_SEQ := MY_LAST_NET_SEQ + 1; */
SELECT NET_DET_SEQ.NEXTVAL INTO MY_LAST_NET_SEQ FROM DUAL ;               INSERT INTO NET_DET
                   (CCN,MPS_TYPE,MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION,MRP_NET_SEQ,DUE_DATE,PQX,
                    SOURCE,REFERENCE,REF_LINE,MAS_LOC,MOVE_FLAG,ORD_QTY,DOCK_DEL_DATE,DUE_ADATE,NEXT_ASSEM,
                   NEXT_ASSEM_REVISION)
                VALUES
                    (MY_CCN,MY_MPS_TYPE,MY_CYCLE,'999',LPAD(TO_CHAR(RPB.LLC),3,'0'),RPB.COMP_ITEM,
                    RPB.COMP_REV,LPAD(TO_CHAR(MY_LAST_NET_SEQ),10),S_DUE_DATE,S_PQX,
                    'RPB',PRP.RP_SCHED,' ',MY_MAS_LOC,' ',S_ORD_QTY,NULL,
                   (TO_CHAR(S_DUE_DATE,'j') - 2378496),PRP.ITEM,PRP.REVISION);
               MRGEN2U_ADD_HDR_COMP(LPAD(TO_CHAR(RPB.LLC),3,'0'),RPB.COMP_ITEM,RPB.COMP_REV,
                                    S_ORD_QTY,S_DUE_DATE);
             END IF;
           END LOOP;
         END IF;
        END IF;
    END LOOP;
END LOOP;
END MRGEN2U_RP;

END C_B0503Q;
/
show errors
