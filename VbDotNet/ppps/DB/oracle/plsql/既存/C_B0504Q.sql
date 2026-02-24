-- Last modified by Cheema for UTF-8 Nov 2006
--last modified 04/11/2000 by cheema to pass lang to mrgenu_cyc
-- add new parameter p_entity on spawn_job procedure by ER5 02/09/2004

 CREATE OR REPLACE PACKAGE C_B0504Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   :
  概要   : (SMP_PACKAGEをカスタマイズ)
  名前   : C_B0504Q
  履歴   :
    2009-12-10  CR)TAKEUCHI  新規作成
*******************************************************************************/

  PROCEDURE SPAWN_JOB
(
  P_CCN                       NET_DET.CCN%TYPE,
  P_MPS_TYPE             NET_DET.MPS_TYPE%TYPE,
  P_CYCLE                   NET_DET.MRP_CYCLE_ID%TYPE,
  P_PROCESS_ID         S_FCOND.PROCESS_ID%TYPE,
  P_BASE_DAY            VARCHAR2,
  P_NUM_PROCS   OUT  NUMBER,
  p_entity        VARCHAR2 DEFAULT ' '  ) ;
PROCEDURE partition_full;
PROCEDURE partition_ccn  ( p_tot_procs NUMBER,p_ccn ccn.ccn%TYPE DEFAULT NULL ,
      p_mrp_or_mps    p_mpitem.mrp_or_mps%TYPE DEFAULT NULL ) ;

PROCEDURE COMPLETED( p_row ROWID  ) ;
PROCEDURE CRASHED(  p_row ROWID DEFAULT  NULL ,
        p_msg VARCHAR2                    DEFAULT NULL,
        p_item item.item%TYPE          DEFAULT NULL,
        p_revision item.revision%TYPE  DEFAULT NULL,
        p_count     NUMBER DEFAULT NULL  ) ;

FUNCTION CHECK_ABORTED( p_ccn ccn.ccn%TYPE,
      p_mps_type   mrp_job. mps_type%TYPE,
     p_cycle net_det.mrp_cycle_id%TYPE )      RETURN CHAR ;

PROCEDURE CHECK_RUNNING( p_ccn ccn.ccn%TYPE,
      p_mps_type   mrp_job. mps_type%TYPE,
     p_cycle net_det.mrp_cycle_id%TYPE )      ;
PROCEDURE exception_procedure(p_msg VARCHAR2 DEFAULT NULL  );


END C_B0504Q ;
/
CREATE OR REPLACE PACKAGE BODY C_B0504Q  AS

PROIV_NULL         CONSTANT      CHAR(1) := ' ';
G_TIME_FMT         CONSTANT      VARCHAR2(8) := 'HH24MISS' ;
G_BIGCHAR                CONSTANT          VARCHAR2(1) :=  CHR(255);
G_BIG_ITEM  CONSTANT  item.item%TYPE := LPAD(CHR(255), 29, CHR(255) );
--UTF-8
TYPE item_count_tab_rec IS RECORD(
     ccn         mrp_cyc.ccn%type,
     mrp_or_mps  varchar2(1),
     items       number
     );
TYPE item_count_tab IS TABLE OF item_count_tab_rec INDEX BY BINARY_INTEGER ;

-- TYPE item_count_tab IS TABLE OF VARCHAR2(17) INDEX BY BINARY_INTEGER ;-- ccn(6), r_or_s (1), item (10)

g_table   item_count_tab ;
g_row_count NUMBER ;
g_cur_row    NUMBER := 1 ;
g_formed       BOOLEAN := FALSE ;
g_ccn           ccn.ccn%TYPE ;
g_mrp_or_mps p_mpitem.mrp_or_mps%TYPE ;
g_interval           NUMBER ;
g_proc_avail              NUMBER ;
g_proc_used              NUMBER ;
g_start_item               item.item%TYPE ;
g_stop_item              item.item%TYPE ;
g_single_ccn              CHAR(1)  ;
g_status                     NUMBER ;
g_total_items                   NUMBER;



CURSOR item_cursor( p_ccn ccn.ccn%TYPE   ,
p_mrp_or_mps    p_mpitem.mrp_or_mps%TYPE,
g_single_ccn  CHAR    ) IS
SELECT DISTINCT ccn, mrp_or_mps ,  item
FROM p_mpitem
WHERE (   g_single_ccn = 'N'   AND  mrp_or_mps IN ( 'R' , 'S' )) OR
      (   g_single_ccn = 'Y'   AND ccn = p_ccn  AND
                  mrp_or_mps  = p_mrp_or_mps )
ORDER BY ccn, mrp_or_mps , item ;
g_rec item_cursor%ROWTYPE ;

PROCEDURE item_count ( p_ccn ccn.ccn%TYPE   ,
 p_mrp_or_mps   p_mpitem.mrp_or_mps%TYPE   ) ;

PROCEDURE get_item ( p_no NUMBER ) ;
PROCEDURE form_values ;

FUNCTION ERROR_FILTER(P_MSG VARCHAR2) RETURN VARCHAR2 IS
LV_MSG VARCHAR2(255);
BEGIN
LV_MSG := P_MSG;
WHILE SUBSTR(UPPER(lv_msg),1,10) = 'ORA-20001:' LOOP

        lv_msg := SUBSTR(lv_msg,11);
END LOOP;
RETURN(lv_msg);
END ERROR_FILTER;


PROCEDURE check_partition(p_ccn ccn.ccn%TYPE,p_mrp_or_mps CHAR);

PROCEDURE exception_procedure(p_msg VARCHAR2 DEFAULT NULL  )  IS
lv_msg VARCHAR2(255);
BEGIN
lv_msg := error_filter(p_msg);
RAISE_APPLICATION_ERROR( -20001 ,lv_msg);
END exception_procedure ;

FUNCTION no_of_processors RETURN NUMBER IS
v_no_procs    mrp_jitm.mrp_jitm_proc_seq%TYPE ;

BEGIN
    SELECT num_proc INTO v_no_procs
      FROM mrp_npro
      WHERE mrp_npro_null_key = PROIV_NULL ;
      IF v_no_procs > 0 THEN
         RETURN v_no_procs ;
      ELSE
         exception_procedure(Glovia.zero_proc) ;
      END IF ;
 END no_of_processors ;


PROCEDURE form_values IS
BEGIN
-- UTF-8
g_ccn := g_table(g_cur_row).ccn  ;
g_mrp_or_mps  := g_table(g_cur_row).mrp_or_mps ;
g_total_items  := g_table(g_cur_row).items ;
g_start_item := PROIV_NULL ;
g_stop_item := G_BIG_ITEM ;
IF   g_total_items < g_proc_avail THEN
    g_proc_used :=  1;
    g_interval := g_total_items ;
ELSE
   g_proc_used :=  g_proc_avail ;
   g_interval := FLOOR(g_total_items / g_proc_used) ;
END IF ;
END form_values ;




PROCEDURE get_item ( p_no NUMBER ) IS
BEGIN
g_status := 0 ;
FOR i IN 1..p_no
LOOP
        FETCH item_cursor INTO g_rec ;
            IF g_rec.ccn != g_ccn OR g_rec.mrp_or_mps != g_mrp_or_mps THEN
               g_status := -1 ;
                EXIT ;
            END IF ;
END LOOP ;
END get_item ;


PROCEDURE item_count ( p_ccn ccn.ccn%TYPE  ,
   p_mrp_or_mps p_mpitem.mrp_or_mps%TYPE   )  IS

CURSOR  mp_cursor IS
SELECT   ccn, mrp_or_mps , COUNT(DISTINCT item) items
FROM p_mpitem
WHERE (   g_single_ccn  = 'N'  AND  mrp_or_mps IN ('R' , 'S' ))
      OR ( g_single_ccn  = 'Y'  AND ccn = p_ccn  AND  mrp_or_mps  = p_mrp_or_mps )
GROUP BY ccn, mrp_or_mps
ORDER BY 1, 2 ;
BEGIN
FOR item_cursor IN mp_cursor
LOOP
g_row_count := mp_cursor%rowcount ;
-- UTF-8
--g_table(mp_cursor%rowcount) := RPAD(item_cursor.ccn,6)||item_cursor.mrp_or_mps
--|| LPAD(TO_CHAR(item_cursor.items),10) ;

g_table(mp_cursor%rowcount).ccn         := item_cursor.ccn;
g_table(mp_cursor%rowcount).mrp_or_mps  := item_cursor.mrp_or_mps;
g_table(mp_cursor%rowcount).items       := item_cursor.items;

END LOOP;
END item_count ;

PROCEDURE partition_ccn  ( p_tot_procs NUMBER,p_ccn ccn.ccn%TYPE DEFAULT NULL ,
      p_mrp_or_mps    p_mpitem.mrp_or_mps%TYPE DEFAULT NULL )  IS
v_fetched       NUMBER;
v_no          NUMBER;


BEGIN
g_proc_avail := p_tot_procs;
IF p_ccn IS NULL   THEN
  g_single_ccn := 'N' ;
  DELETE mrp_jitm ;
ELSE
   g_single_ccn := 'Y'  ;
  DELETE mrp_jitm
  WHERE ccn = p_ccn AND mrp_or_mps = p_mrp_or_mps ;
END IF ;
item_count(p_ccn , p_mrp_or_mps) ;
OPEN item_cursor ( p_ccn , p_mrp_or_mps, g_single_ccn ) ;
g_cur_row := 1;
WHILE g_cur_row <= g_row_count
LOOP
     form_values ;
     v_fetched := 0;
     FOR counter IN 1..g_proc_avail
     LOOP
           IF counter >= g_proc_used OR counter = g_proc_avail  THEN
              g_stop_item := G_BIG_ITEM ;
                v_no := g_total_items - v_fetched;
                  get_item(v_no);
                  v_fetched := v_fetched + v_no;
           ELSE
                   IF g_total_items - v_fetched < g_interval THEN
                        v_no := g_total_items - v_fetched;
                   ELSE
                        v_no := g_interval;
                   END IF;
                   get_item(v_no);
                   v_fetched := v_fetched + v_no;
               g_stop_item := g_rec.item ;
           END IF ;
           IF g_stop_item >= g_start_item THEN
                  BEGIN
                   INSERT INTO mrp_jitm ( ccn , mrp_or_mps, mrp_jitm_proc_seq, start_item , stop_item )
                       VALUES ( g_ccn , g_mrp_or_mps , counter , g_start_item , g_stop_item );
                 EXCEPTION WHEN DUP_VAL_ON_INDEX THEN
                 NULL;
                 END;
            g_start_item := g_stop_item ;
          ELSE
             NULL ; -- exception_procedure ;
          END IF ;
  END LOOP ;-- counter
  g_cur_row := g_cur_row + 1;
END LOOP ;
CLOSE item_cursor ;
EXCEPTION
WHEN OTHERS THEN
CLOSE item_cursor;
RAISE;
END partition_ccn;

PROCEDURE partition_full IS
v_num_of_procs  NUMBER;
BEGIN
v_num_of_procs := no_of_processors;
partition_ccn(v_num_of_procs);
END partition_full;

FUNCTION CHECK_ABORTED( p_ccn ccn.ccn%TYPE,
      p_mps_type   mrp_job.mps_type%TYPE,
     p_cycle net_det.mrp_cycle_id%TYPE )      RETURN CHAR IS

v_ret CHAR(1) := 'Y' ;
BEGIN
BEGIN
                SELECT 'Y'   INTO V_RET
                FROM MRP_JOB
                WHERE  ABORT_FLAG = 'Y'
                      AND CCN = P_CCN
                         AND  MPS_TYPE = P_MPS_TYPE
                     AND   MRP_CYCLE_ID = P_CYCLE
                             AND   ROWNUM < 2 ;
EXCEPTION
        WHEN NO_DATA_FOUND THEN
                V_RET := 'N' ;
END ;
RETURN V_RET ;
END CHECK_ABORTED ;

PROCEDURE CHECK_RUNNING( p_ccn ccn.ccn%TYPE,
      p_mps_type   mrp_job. mps_type%TYPE,
     p_cycle net_det.mrp_cycle_id%TYPE )     IS

v_count  NUMBER := 0 ;
BEGIN
SELECT COUNT(*) INTO v_count
FROM mrp_job, user_jobs
WHERE    ccn = p_ccn
    AND    p_mps_type = mps_type
    AND    mrp_cycle_id = p_cycle
    AND     num = job ;
IF  v_count > 0 THEN
    EXCEPTION_PROCEDURE(Glovia.cyc_running );
END IF ;
EXCEPTION
        WHEN NO_DATA_FOUND THEN
                NULL ;
END check_running ;


PROCEDURE CRASHED(  p_row ROWID DEFAULT  NULL ,
        p_msg VARCHAR2                    DEFAULT NULL,
        p_item item.item%TYPE          DEFAULT NULL,
        p_revision item.revision%TYPE  DEFAULT NULL,
        p_count     NUMBER DEFAULT NULL  )   IS
v_job NUMBER ;
lv_msg  VARCHAR2(255);
BEGIN
ROLLBACK ;
lv_msg := error_filter(p_msg);
IF p_row IS NOT NULL THEN
  UPDATE mrp_job SET abort_flag = 'Y' ,
                               netting_completed_flag = 'Y' ,
                               err_mesg_text = SUBSTR(lv_msg,1,60) ,
                                last_item        = NVL(p_item,last_item),
                                last_revision    = NVL(p_revision ,last_revision),
               stop_item        = NVL(p_item,last_item),
                                tot_cnt = NVL(p_count,tot_cnt)
   WHERE ROWID = p_row ;
    SELECT num INTO v_job
     FROM mrp_job
      WHERE ROWID = p_row ;
      /* can't remove job from que
        IF v_job IS NOT NULL THEN
              SYS.DBMS_JOB.REMOVE(v_job) ;
        END IF;
        */
   COMMIT;
END IF ;
exception_procedure(p_msg) ;
EXCEPTION
        WHEN NO_DATA_FOUND THEN
         exception_procedure(Glovia.mrp_job_cr);
END crashed  ;


PROCEDURE COMPLETED( p_row ROWID  ) IS
 v_job NUMBER ;
BEGIN
        UPDATE mrp_job SET netting_completed_flag = 'Y'
            WHERE ROWID = p_row ;
            SELECT num INTO v_job
        FROM mrp_job
        WHERE ROWID = p_row ;
        /* can't remove job from the que
        IF v_job IS NOT NULL THEN
        SYS.DBMS_JOB.REMOVE(v_job) ;
        END IF;
        */
           COMMIT;
EXCEPTION
        WHEN OTHERS THEN
                 exception_procedure( Glovia.mrp_job_co ) ;

END completed ;



PROCEDURE SPAWN_JOB(P_CCN               NET_DET.CCN%TYPE,
                    P_MPS_TYPE          NET_DET.MPS_TYPE%TYPE,
                    P_CYCLE             NET_DET.MRP_CYCLE_ID%TYPE,
                    P_PROCESS_ID        S_FCOND.PROCESS_ID%TYPE,
                    P_BASE_DAY          VARCHAR2,
                    P_NUM_PROCS   OUT   NUMBER,
                    p_entity            VARCHAR2 DEFAULT ' ' )  IS

  V_NUMBER_OF_PROCESSES     NUMBER := 0;
  V_JOB_NUM                 NUMBER :=0;
  V_TEXT_CONST              VARCHAR2(200);
  V_TEXT_VAR                VARCHAR2(254);
  V_START_ITEM              ITEM_CCN.ITEM%TYPE;
  V_STOP_ITEM               ITEM_CCN.ITEM%TYPE ;
  V_MRP_OR_MPS              CHAR(1);
  V_PROCESS_NO              NUMBER := 0 ;

  CURSOR JITEM IS
    SELECT MRP_JITM_PROC_SEQ, START_ITEM, STOP_ITEM
    FROM MRP_JITM
    WHERE CCN = P_CCN
      AND   MRP_OR_MPS = V_MRP_OR_MPS ;
BEGIN

  COMMIT;

  V_NUMBER_OF_PROCESSES := NO_OF_PROCESSORS ;

  P_NUM_PROCS := V_NUMBER_OF_PROCESSES ;

  IF P_MPS_TYPE = ' '  THEN
    V_MRP_OR_MPS := 'R' ;
  ELSE
    V_MRP_OR_MPS := 'S';
  END IF;

  IF p_entity = 'Y' THEN
    V_TEXT_CONST  := 'Mregenu.MRGENU_CYC('||
                    '''' || P_CCN         || '''' || ',' ||
                    '''' || P_MPS_TYPE    || '''' || ',' ||
                    '''' || P_CYCLE       || '''' || ',' ||
                    '''' || P_PROCESS_ID  || '''' || ',' ||
                    '''' || P_BASE_DAY    || '''' || ',' ||
                    V_NUMBER_OF_PROCESSES ||','  ;
  ELSE
    -- 2009/10/22 CR)TAKEUCHI DEL-START
    -- V_TEXT_CONST  := 'Mrgenu.MRGENU_CYC('||
    --                 '''' || P_CCN         || '''' || ',' ||
    --                 '''' || P_MPS_TYPE    || '''' || ',' ||
    --                 '''' || P_CYCLE       || '''' || ',' ||
    --                 '''' || P_PROCESS_ID  || '''' || ',' ||
    --                 '''' || P_BASE_DAY    || '''' || ',' ||
    --                 V_NUMBER_OF_PROCESSES ||','  ;
    -- 2009/10/22 CR)TAKEUCHI DEL-END
    -- 2009/10/22 CR)TAKEUCHI DEL-START
    V_TEXT_CONST  := 'C_B0502Q.MRGENU_CYC('||
                     '''' || P_CCN         || '''' || ',' ||
                     '''' || P_MPS_TYPE    || '''' || ',' ||
                     '''' || P_CYCLE       || '''' || ',' ||
                     '''' || P_PROCESS_ID  || '''' || ',' ||
                     '''' || P_BASE_DAY    || '''' || ',' ||
                     V_NUMBER_OF_PROCESSES ||','  ;
    -- 2009/10/22 CR)TAKEUCHI DEL-END
  END IF ;

  CHECK_PARTITION(P_CCN,V_MRP_OR_MPS);

  V_PROCESS_NO := 0 ;

  FOR MRP_JITM_CUR IN JITEM LOOP
    V_START_ITEM := MRP_JITM_CUR.START_ITEM;
    V_STOP_ITEM := MRP_JITM_CUR.STOP_ITEM ;
    V_PROCESS_NO := V_PROCESS_NO + 1 ;

    V_TEXT_VAR  := V_TEXT_CONST  ||   V_PROCESS_NO  ||','''||Glovia.lang||''');' ;

    IF V_NUMBER_OF_PROCESSES = 1 THEN
      V_JOB_NUM := NULL;
    ELSE
      SYS.DBMS_JOB.SUBMIT(V_JOB_NUM, V_TEXT_VAR , SYSDATE,  NULL,  NULL );
    END IF;

    INSERT INTO MRP_JOB(CCN
                       ,MPS_TYPE
                       ,MRP_CYCLE_ID
                       ,MRP_JITM_PROC_SEQ
                       ,NUM
                       ,START_ITEM
                       ,STOP_ITEM
                       ,START_DATE
                       ,START_TIME )
                    VALUES
                      (P_CCN
                      ,P_MPS_TYPE
                      ,P_CYCLE
                      ,V_PROCESS_NO
                      ,V_JOB_NUM
                      ,V_START_ITEM
                      ,V_STOP_ITEM
                      ,SYSDATE
                      ,TO_CHAR(SYSDATE,G_TIME_FMT)
                      );
  END LOOP;
  COMMIT;
END SPAWN_JOB ;

PROCEDURE check_partition(p_ccn ccn.ccn%TYPE,p_mrp_or_mps CHAR) IS

  CURSOR JITEM IS
    SELECT MRP_JITM_PROC_SEQ
         , START_ITEM
         , STOP_ITEM
    FROM MRP_JITM
    WHERE CCN = P_CCN
      AND   MRP_OR_MPS = P_MRP_OR_MPS
    ORDER BY Glovia_To_Number(MRP_JITM_PROC_SEQ);

  V_START_ITEM    ITEM.ITEM%TYPE;
  V_STOP_ITEM             ITEM.ITEM%TYPE;
  V_PROCESS_NO    NUMBER;
  V_ERROR         CHAR;
  V_NUMBER_OF_PROCESSES            NUMBER := 0;
  V_RETRIES               NUMBER := 0;

BEGIN

  V_NUMBER_OF_PROCESSES := NO_OF_PROCESSORS ;
  <<RESTART>>
  NULL;
  V_START_ITEM := ' ';
  V_PROCESS_NO := 0 ;
  V_ERROR := ' ';
  V_RETRIES := V_RETRIES + 1;
  IF V_RETRIES > 2 THEN
    EXCEPTION_PROCEDURE(Glovia.partn_fail);
  END IF;
  FOR MRP_JITM_CUR IN JITEM LOOP
        IF ( (MRP_JITM_CUR.START_ITEM != V_START_ITEM)  OR
                  ( MRP_JITM_CUR.MRP_JITM_PROC_SEQ - V_PROCESS_NO != 1 ) OR
                        (MRP_JITM_CUR.START_ITEM > MRP_JITM_CUR.STOP_ITEM) ) THEN
                V_ERROR := 'Y';
                EXIT;
        ELSE
                V_START_ITEM := MRP_JITM_CUR.STOP_ITEM ;
                V_PROCESS_NO := V_PROCESS_NO + 1 ;
        END IF ;
END LOOP;
IF V_START_ITEM != LPAD(g_bigchar,29,g_bigchar) OR V_PROCESS_NO != V_NUMBER_OF_PROCESSES THEN
        V_ERROR := 'Y';
END IF;
IF V_ERROR = 'Y' THEN
        DELETE MRP_JITM
             WHERE CCN = P_CCN AND MRP_OR_MPS = P_MRP_OR_MPS ;
      PARTITION_CCN(V_NUMBER_OF_PROCESSES,P_CCN, P_MRP_OR_MPS );
        GOTO RESTART;
END IF;

END CHECK_PARTITION;


END C_B0504Q ;
/
show errors
