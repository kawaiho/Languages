CREATE OR REPLACE PACKAGE C_A0101Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 部品表正展開
  概要   : 引数に従って部品表を正展開してワークテーブルに結果を書き出す
  名前   : C_A0501Q
  履歴   :

    2009/08/06  CR)TAKEUCHI  新規作成 V1.001  【0.5次】
    －ALT_COMPが入っていても下位展開するようにする
    －BOM.不良率を S_MLBOMのGRP_IDに設定するように修正
    －BOM.USER_ALPHA1の1桁目を S_MLBOMのproformaに設定するように修正

    2010/05/06 CR)ITOH V1.002  【1.5次】
    －選択品の代表品番に対して、S_MLT.ALTに'00'を設定するように修正
    －不良率の取得元を、BOM.COMP_SHRINK_PCTからBOM.USER_NUM1に変更

    2010/12/14 CR)takeuchi V1.003  インシデント番号：A-SH11-022
    －日付指定の場合に、その日付で有効な構成を表示するのでなく、
    －指定日以前、指定日、指定日以降それぞれを選択出来るようにする。

*******************************************************************************/
PROCEDURE MAIN(P_PROCESS_ID            S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                   CCN.CCN%TYPE,
               P_ITEM                  BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_BCR_ALT               BOM.BCR_ALT%TYPE,
               P_ASSEM_QTY             VARCHAR2,
               P_INCL_COST             VARCHAR2,
               P_INCL_ALT              VARCHAR2,
               P_EFFDATE               DATE,
							 /* 2010/12/14 cr)takeuchi add-start v1.003 */
               P_EFFDATE_KBN           VARCHAR2,   -- 日付適用区分('1:以前 2:その日 3:以降')
							 /* 2010/12/14 cr)takeuchi add-end   v1.003 */
               P_SUMMARY               VARCHAR2,
               P_SORT                  VARCHAR2,
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N');

PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE
                   ,BM_COMP_REV BOM.COMP_REV%TYPE
                   ,BM_ALT_COMP BOM.ALT_COMP%TYPE
                   ,BM_COMP_QTY BOM.COMP_QTY%TYPE
                   ,BM_EFFBEG BOM.EFFBEG%TYPE
                   ,BM_EFFEND BOM.EFFEND%TYPE
                   ,BM_BALLOON BOM.BALLOON%TYPE
                  /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
                  ,BM_STOP_FLAG     VARCHAR2
                  /* 2010/05/06 CR)ITOH V1.002  UPD-START */
                  ,bm_user_num1 BOM.user_num1%TYPE
                  /* 2010/05/06 CR)ITOH V1.002  UPD-END */
                  /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
                   );
/* 2010/05/06 CR)ITOH V1.002  ADD-START */
PROCEDURE UPDATE_MLT;
/* 2010/05/06 CR)ITOH V1.002  ADD-END */

END C_A0101Q;
/
CREATE OR REPLACE PACKAGE BODY C_A0101Q  AS

	S_CURRENT                NUMBER;
	S_TAIL                   NUMBER;
	S_NEXT_LEVEL             NUMBER;
	S_PARENT_MANUAL          CHAR;
	S_COMP_SEQ               NUMBER;
	S_KEY_1                  S_MLBOM.SML_BOM_KEY%TYPE;
	S_SAVE_KEY               S_MLBOM.SML_BOM_KEY%TYPE;
	S_START                  NUMBER;
	S_END                    NUMBER;
	TEMP_COST                COST_ITM.ITEM_COST21%TYPE;
	TEMP_VA_COST             CST_IDET.VA_COST_AMT21%TYPE;
	TEMP_MAKE                ITEM_CCN.MAKE%TYPE;
	TEMP_MANUAL              COST_ITM.COST_MANUAL%TYPE;
	PART1                    S_MLBOM.SML_BOM_KEY%TYPE;
	PART2                    S_MLBOM.SML_BOM_KEY%TYPE;
	PART3                    S_MLBOM.SML_BOM_KEY%TYPE;
	S_EFFDATE                DATE;
	S_ASSEM_QTY              NUMBER;
	S_CUR                    S_MLT%ROWTYPE;
	MY_PROCESS_ID            S_MLT.PROCESS_ID%TYPE;


	/* 2010/12/14 cr)takeuchi add-start v1.003 */
  c_effdate_kbn_bef     CONSTANT VARCHAR2(1) := '1';  -- 指定日以前
  c_effdate_kbn_cur     CONSTANT VARCHAR2(1) := '2';  -- 指定日
  c_effdate_kbn_aft     CONSTANT VARCHAR2(1) := '3';  -- 指定日以後
	/* 2010/12/14 cr)takeuchi add-end   v1.003 */


PROCEDURE MAIN(P_PROCESS_ID     S_MLBOM.PROCESS_ID%TYPE,
               P_CCN                      CCN.CCN%TYPE,
               P_ITEM                     BOM.ITEM%TYPE,
               P_REVISION              BOM.REVISION%TYPE,
               P_BCR_TYPE              BOM.BCR_TYPE%TYPE,
               P_BCR_ALT               BOM.BCR_ALT%TYPE,
               P_ASSEM_QTY             VARCHAR2,
               P_INCL_COST             VARCHAR2,
               P_INCL_ALT              VARCHAR2,
               P_EFFDATE               DATE,
							 /* 2010/12/14 cr)takeuchi add-start v1.003 */
               P_EFFDATE_KBN           VARCHAR2,   -- 日付適用区分('1:以前 2:その日 3:以降')
							 /* 2010/12/14 cr)takeuchi add-end   v1.003 */
               P_SUMMARY               VARCHAR2,
               P_SORT                  VARCHAR2,
               P_SERIAL_TRACE VARCHAR2 DEFAULT 'N') IS

/* 2010/12/14 cr)takeuchi del-start v1.003 */
--CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
--               B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
/* 2010/12/14 cr)takeuchi del-end   v1.003 */
/* 2010/12/14 cr)takeuchi add-start v1.003 */
CURSOR BOM_CUR(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
               B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2,B_EFFDATE_KBN VARCHAR2)
/* 2010/12/14 cr)takeuchi add-end   v1.003 */

IS
  SELECT comp_item
        ,comp_rev
        ,alt_comp
        ,comp_qty
        ,effbeg
        ,effend
        ,balloon
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        ,NVL(SUBSTR(user_alpha1,1,1),' ') stop_flag
        /* 2010/05/06 CR)ITOH V1.002  UPD-START */
        ,user_num1
        /* 2010/05/06 CR)ITOH V1.002  UPD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */
    FROM bom
   WHERE (ccn = b_ccn)
     AND (bcr_type = b_bcr_type)
     AND (item = b_item)
     AND (revision = b_revision)
     AND (bcr_alt = b_bcr_alt)

		/* 2010/12/14 cr)takeuchi del-start v1.003 */
     --AND (b_effdate IS NULL OR ((effbeg IS NULL OR effbeg <= b_effdate)
     --AND (effend IS NULL OR effend >= b_effdate)))
		/* 2010/12/14 cr)takeuchi del-start v1.003 */
		/* 2010/12/14 cr)takeuchi add-start v1.003 */
     AND (
           (B_EFFDATE_KBN = c_effdate_kbn_bef AND (b_effdate IS NULL OR (effbeg IS NULL OR effbeg <= b_effdate)))
        OR (B_EFFDATE_KBN = c_effdate_kbn_cur AND (b_effdate IS NULL OR ((effbeg IS NULL OR effbeg <= b_effdate) AND (effend IS NULL OR effend >= b_effdate))))
        OR (B_EFFDATE_KBN = c_effdate_kbn_aft AND (b_effdate IS NULL OR (effend IS NULL OR effend >= b_effdate)))
          )
		/* 2010/12/14 cr)takeuchi add-start v1.003 */
     AND (b_incl_alt = 'Y' OR alt_comp = ' ')
         -- PRD1102-02/16/05-check for serial trace
     AND (serial_trace = DECODE(p_serial_trace , 'N', serial_trace , p_serial_trace))
   ORDER BY bom_useq;


CURSOR BOM_CUR2(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
IS
  SELECT comp_item
        ,comp_rev
        ,alt_comp
        ,comp_qty
        ,effbeg
        ,effend
        ,balloon
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        ,NVL(SUBSTR(user_alpha1,1,1),' ') stop_flag
        /* 2010/05/06 CR)ITOH V1.002  UPD-START */
        ,user_num1
        /* 2010/05/06 CR)ITOH V1.002  UPD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */
    FROM bom
   WHERE (ccn = b_ccn)
     AND (bcr_type = b_bcr_type)
     AND (item = b_item)
     AND (revision = b_revision)
     AND (bcr_alt = b_bcr_alt)
     AND (b_effdate IS NULL OR ((effbeg IS NULL OR effbeg <= b_effdate)
     AND (effend IS NULL OR effend >= b_effdate)))
     AND (b_incl_alt = 'Y' OR alt_comp = ' ')
         -- PRD1102-02/16/05-check for serial trace
     AND (serial_trace = DECODE(p_serial_trace , 'N', serial_trace , p_serial_trace))
   ORDER BY comp_item
           ,comp_rev;

CURSOR BOM_CUR3(B_CCN CCN.CCN%TYPE,B_BCR_TYPE BOM.BCR_TYPE%TYPE,B_ITEM BOM.ITEM%TYPE,
                B_REVISION BOM.REVISION%TYPE,B_BCR_ALT BOM.BCR_ALT%TYPE,B_EFFDATE DATE,B_INCL_ALT VARCHAR2)
IS
  SELECT comp_item
        ,comp_rev
        ,alt_comp
        ,comp_qty
        ,effbeg
        ,effend
        ,balloon
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        ,NVL(SUBSTR(user_alpha1,1,1),' ') stop_flag
        /* 2010/05/06 CR)ITOH V1.002  UPD-START */
        ,user_num1
        /* 2010/05/06 CR)ITOH V1.002  UPD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */
    FROM bom
   WHERE (ccn = b_ccn)
     AND (bcr_type = b_bcr_type)
     AND (item = b_item)
     AND (revision = b_revision)
     AND (bcr_alt = b_bcr_alt)
     AND (b_effdate IS NULL OR ((effbeg IS NULL OR effbeg <= b_effdate)
     AND (effend IS NULL OR effend >= b_effdate)))
     AND (b_incl_alt = 'Y' OR alt_comp = ' ')
         -- PRD1102-02/16/05-check for serial trace
     AND (serial_trace = DECODE(p_serial_trace , 'N', serial_trace , p_serial_trace))
   ORDER BY balloon;

BEGIN

  MY_PROCESS_ID := P_PROCESS_ID;
  DELETE S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;
  COMMIT;

  IF P_EFFDATE = TO_DATE('01011800','MMDDYYYY') THEN
    S_EFFDATE := NULL;
  ELSE
    S_EFFDATE := P_EFFDATE;
  END IF;

  S_ASSEM_QTY := GLOVIA_TO_NUMBER(P_ASSEM_QTY);

  INSERT INTO s_mlt
         (process_id
         ,s_mlt_seq
         ,KEY
         ,item
         ,revision
         ,alt
         ,bcr_alt
         ,lvl_
         ,qty
         ,assem
         ,MANUAL
         ,COST
         ,make
         ,effbeg
         ,effend
         ,NEXT
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
         ,grp_id
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
         )
  VALUES (p_process_id
         ,'0000001'
         ,' '
         ,p_item
         ,p_revision
         ,p_bcr_alt
         ,' '
         ,0
         ,s_assem_qty
         ,' '
         ,' '
         ,0
         ,' '
         ,NULL
         ,NULL
         ,' '
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
         ,'0'
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
         ) ;

  S_CURRENT := 0;
  S_TAIL := 1;

  WHILE S_TAIL > S_CURRENT LOOP

    S_CURRENT := S_CURRENT + 1;

    SELECT *
      INTO S_CUR
      FROM S_MLT
      WHERE (PROCESS_ID = MY_PROCESS_ID)
        AND (S_MLT_SEQ = LPAD(TO_CHAR(S_CURRENT),7,0));
    IF S_CUR.LVL_ > 32 THEN
      EXIT;
    END IF;

    /*IF S_CUR.ALT != ' ' AND S_CUR.LVL_ != 0 THEN GOTO NEXT; END IF;*/
    S_NEXT_LEVEL := S_CUR.LVL_ + 1;
    S_PARENT_MANUAL := S_CUR.MANUAL;
    S_COMP_SEQ := 0;
    S_KEY_1 := S_CUR.KEY;

    /*S_START := S_CUR.LVL_ * 3 + 1;
      S_END := S_START + 2;
    */

    S_START := S_CUR.LVL_ * 4 + 1;
    S_END := S_START + 3;

    TEMP_COST := 0;
    TEMP_VA_COST := 0;
    TEMP_MAKE := ' ';
    TEMP_MANUAL := ' ';

    IF P_INCL_COST != 'Y' OR S_PARENT_MANUAL = 'Y' THEN
      NULL;
    ELSE
      BEGIN
        SELECT item_cost21
                ,cost_manual INTO temp_cost
                ,temp_manual
            FROM cost_itm
           WHERE ccn = p_ccn
             AND bcr_type = p_bcr_type
             AND item = s_cur.item
             AND revision = s_cur.revision
             AND bcr_alt = s_cur.alt;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
      END;

      BEGIN
        SELECT va_cost_amt21
            INTO temp_va_cost
            FROM cst_idet
           WHERE ccn = p_ccn
             AND bcr_type = p_bcr_type
             AND item = s_cur.item
             AND revision = s_cur.revision
             AND bcr_alt = s_cur.alt;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          NULL;
      END;

      BEGIN
        SELECT make INTO temp_make
          FROM v_itmccn
          WHERE ccn = p_ccn
            AND item = s_cur.item
            AND revision = s_cur.revision
            AND bcr_alt = s_cur.alt;

        IF TEMP_MANUAL = 'Y' OR TEMP_MAKE != 'Y' THEN
          S_PARENT_MANUAL := 'Y';

          UPDATE s_mlt
            SET cost = temp_cost * s_cur.qty
              WHERE (process_id = my_process_id)
               AND s_mlt_seq = s_cur.s_mlt_seq;
        ELSE
          UPDATE s_mlt
            SET cost = temp_va_cost * s_cur.qty
              WHERE (process_id = my_process_id)
                AND s_mlt_seq = s_cur.s_mlt_seq;
        END IF;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN NULL;
      END;
    END IF;

    IF P_SORT = 'S' THEN
      /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
      --FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,S_CUR.ALT,S_EFFDATE,P_INCL_ALT) LOOP
      /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */

			/* 2012/12/14 cr)takeuchi del-start v1.003 */
      /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
      --FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,' ',S_EFFDATE,P_INCL_ALT) LOOP
      /* 2009/08/06 CR)TAKEUCHI V1.001 ADD-END */
			/* 2012/12/14 cr)takeuchi del-end   v1.003 */
      /* 2010/12/14 CR)TAKEUCHI add-start v1.003 */
      FOR BM IN BOM_CUR(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,' ',S_EFFDATE,P_INCL_ALT,P_EFFDATE_KBN) LOOP
      /* 2010/12/14 CR)TAKEUCHI add-end   v1.003 */

        S_SAVE_KEY := S_KEY_1 ;

        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        --BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */

        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
        /* 2010/05/06 CR)ITOH V1.002  ADD-START */
        BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,BM.STOP_FLAG,bm.user_num1);
        /* 2010/05/06 CR)ITOH V1.002  ADD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */

        S_KEY_1 := S_SAVE_KEY ;

      END LOOP;

    END IF;

    IF P_SORT = 'C' THEN
      FOR BM IN BOM_CUR2(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,S_CUR.ALT,S_EFFDATE,P_INCL_ALT)  LOOP
        S_SAVE_KEY := S_KEY_1 ;

        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        --BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
        /* 2010/05/06 CR)ITOH V1.002  ADD-START */
        BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,BM.STOP_FLAG,bm.user_num1);
        /* 2010/05/06 CR)ITOH V1.002  ADD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */

        S_KEY_1 := S_SAVE_KEY;
      END LOOP;
    END IF;

    IF P_SORT = 'B' THEN
      FOR BM IN BOM_CUR3(P_CCN,P_BCR_TYPE,S_CUR.ITEM,S_CUR.REVISION,S_CUR.ALT,S_EFFDATE,P_INCL_ALT) LOOP
        S_SAVE_KEY:= S_KEY_1 ;

        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-START */
        --BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON);
        /* 2009/08/06 CR)TAKEUCHI V1.001  DEL-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
        /* 2010/05/06 CR)ITOH V1.002  ADD-START */
        BOM_PROC(BM.COMP_ITEM,BM.COMP_REV,BM.ALT_COMP,BM.COMP_QTY,BM.EFFBEG,BM.EFFEND,BM.BALLOON,BM.STOP_FLAG,bm.user_num1);
        /* 2010/05/06 CR)ITOH V1.002  ADD-END */
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */

        S_KEY_1 := S_SAVE_KEY;
      END LOOP;
    END IF;

    <<NEXT>>
    NULL;
    COMMIT;
  END LOOP;
  
  /* 2010/05/06 CR)ITOH V1.002  ADD-START */
  UPDATE_MLT();
  COMMIT;
  /* 2010/05/06 CR)ITOH V1.002  ADD-END */

  DELETE S_MLBOM WHERE PROCESS_ID = P_PROCESS_ID;

  COMMIT;

  INSERT INTO s_mlbom
         (process_id
         ,sml_bom_key
         ,item
         ,revision
         ,alt
         ,bcr_alt
         ,lvl_
         ,qty
         ,assem
         ,parent_cost_manual
         ,COST
         ,item_ccn_make
         ,effbeg
         ,effend
         ,balloon
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
         ,proforma
         ,grp_id
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
         )
  SELECT my_process_id
        ,KEY
        ,item
        ,revision
        ,alt
        ,bcr_alt
        ,lvl_
        ,qty
        ,assem
        ,MANUAL
        ,COST
        ,make
        ,effbeg
        ,effend
        ,balloon
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
       ,proforma
       ,grp_id
        /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
    FROM s_mlt
   WHERE process_id = my_process_id;

  COMMIT;

  IF P_SUMMARY = 'Y' THEN
    INSERT INTO s_sumqav
           (process_id
           ,item
           ,revision
           ,total_reqd_qty)
    SELECT process_id
          ,item
          ,revision
          ,SUM(qty)
      FROM s_mlt
     WHERE process_id = my_process_id
     GROUP BY process_id
             ,item
             ,revision;
  END IF;

  COMMIT;

  DELETE S_MLT WHERE PROCESS_ID = MY_PROCESS_ID;
  COMMIT;
END MAIN;

PROCEDURE BOM_PROC(BM_COMP_ITEM BOM.COMP_ITEM%TYPE
                  ,BM_COMP_REV BOM.COMP_REV%TYPE
                  ,BM_ALT_COMP BOM.ALT_COMP%TYPE
                  ,BM_COMP_QTY BOM.COMP_QTY%TYPE
                  ,BM_EFFBEG BOM.EFFBEG%TYPE
                  ,BM_EFFEND BOM.EFFEND%TYPE
                  ,BM_BALLOON BOM.BALLOON%TYPE
                  /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
                  ,BM_STOP_FLAG VARCHAR2
                  /* 2010/05/06 CR)ITOH V1.002  ADD-START */
                  ,bm_user_num1 BOM.user_num1%TYPE
                  /* 2010/05/06 CR)ITOH V1.002  ADD-END */
                  /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
                  )

IS
  S_TEMP_QTY      S_MLT.QTY%TYPE;
BEGIN
  S_COMP_SEQ := S_COMP_SEQ + 1;
  S_TAIL := S_TAIL + 1;
  IF S_START = 1 THEN
    PART1 := NULL;
  ELSE
    PART1 := SUBSTR(S_KEY_1,1,S_START - 1);
  END IF;

  PART2 := LPAD(S_COMP_SEQ,4,'0');
  PART3 := SUBSTR(S_KEY_1,S_END + 1);
  S_KEY_1 := PART1 || PART2 || PART3;

  IF S_ASSEM_QTY != 0 THEN
    S_TEMP_QTY := S_CUR.QTY * BM_COMP_QTY;
  ELSE
    S_TEMP_QTY := BM_COMP_QTY;
  END IF;


  INSERT INTO s_mlt
         (process_id
         ,s_mlt_seq
         ,KEY
         ,item
         ,revision
         ,alt
         ,bcr_alt
         ,lvl_
         ,qty
         ,assem
         ,MANUAL
         ,COST
         ,make
         ,effbeg
         ,effend
         ,NEXT
         ,balloon
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
         ,proforma
         ,grp_id
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
         )
  VALUES (my_process_id
         ,LPAD(TO_CHAR(s_tail)
         ,7
         ,0)
         ,s_key_1
         ,bm_comp_item
         ,bm_comp_rev
         ,bm_alt_comp
         ,' '
         ,s_next_level
         ,s_temp_qty
         ,' '
         ,s_parent_manual
         ,0
         ,' '
         ,bm_effbeg
         ,bm_effend
         ,' '
         ,bm_balloon
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-START */
         ,bm_stop_flag
          /* 2010/05/06 CR)ITOH V1.002  ADD-START */
         ,TO_CHAR(bm_user_num1)
          /* 2010/05/06 CR)ITOH V1.002  ADD-END */
          /* 2009/08/06 CR)TAKEUCHI V1.001  ADD-END */
         ) ;

END BOM_PROC;

/* 2010/05/06 CR)ITOH V1.002  ADD-START */
PROCEDURE UPDATE_MLT
IS

-- 選択品の上位のキーと選択品のレベルを取得する
CURSOR MLT_CUR
IS
  SELECT SUBSTR(TRIM(key), 1, LENGTHB(key) - 4) AS key
        ,lvl_
    FROM s_mlt
   WHERE (process_id = MY_PROCESS_ID)
     AND ALT <> ' '
   GROUP BY SUBSTR(TRIM(key), 1, lengthb(key) - 4), lvl_
   ORDER BY LVL_, key;

BEGIN

  -- 選択品を持つ上位品毎に繰り返し、選択品の代表に'00'を設定する
  FOR MLT IN MLT_CUR LOOP
    
    UPDATE s_mlt
       SET alt = '00'
     WHERE (process_id = MY_PROCESS_ID)
       AND  lvl_ = mlt.lvl_
       AND  key LIKE mlt.key || '____'
       AND  alt = ' ';
    
  END LOOP;

END UPDATE_MLT;
/* 2010/05/06 CR)ITOH V1.002  ADD-END */


END C_A0101Q;
/
