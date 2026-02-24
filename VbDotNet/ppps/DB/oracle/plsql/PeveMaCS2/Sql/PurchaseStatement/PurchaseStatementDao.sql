<?xml version="1.0" encoding="utf-8" ?> 
<Sql>

  <!-- 
*************************************************************************
Summary:仕入明細表_Edigate接頭語
Author:
************************************************************************** 
-->
  <Query id="PurchaseStatementEdigatePrefix">
    SELECT
        CHARACTERS_SHORT2
    FROM
      C_X107D
    WHERE
        CCN = :CCN
    AND MAS_LOC = 'ALL'
    AND CODE_KEY1 = 'SLIP_DIV'
    AND CODE_KEY2 = '03'
  </Query>

  <!-- 
*************************************************************************
Summary:仕入明細表_直材間材
Author:
************************************************************************** 
-->
  <Query id="SelectPurchaseStatementInitCalcDate">
    SELECT
        NUMERICAL1
       ,NUMERICAL2
    FROM
      C_X107D
    WHERE
        CCN = :CCN
    AND MAS_LOC = 'ALL'
    AND CODE_KEY1 = 'PURCHASE_AMOUNT_REPORT'
    AND CODE_KEY2 = 'INIT_CALC_DATE'
  </Query>

  <!-- 
*************************************************************************
Summary:仕入明細表_表紙_明細
Author:
************************************************************************** 
-->
  <Query id="SelectPurchaseStatement">
    SELECT
      MES.LINE_BEF1    K1
     ,MES.LINE_BEF2    K2
     ,MES.LINE_BEF3    K3
     ,MES.LINE_BEF4    K4
     ,MES.LINE_BEF5    K5
     ,MES.LINE_BEF6    K6
     ,MES.LINE_BEF7    K7
     ,MES.LINE_BEF8    K8
     ,MES.LINE_BEF9    K9
     ,MES.LINE_BEF10   K10
    ,HIST.CCN                  KAI_CD
    ,HIST.MAS_LOC              MLOC_CD
    ,HIST.VENDOR               SIRE_CD
--[2010/11/15] Add    ,HIST.PEVE_ORDER_NUM       D_NO
    ,TRIM(HIST.ORDER_NUM)       D_NO
    ,TO_CHAR(SYSDATE,'YYYYMMDD') PRINT_DATE
    ,CCN.NAME                  KAI_NM
    ,MAS_LOC.MLOC_DESC         MLOC_NM
    ,TO_CHAR(TO_DATE(:REC_DATE_TO,'YYYY/MM/DD'),'MM') TAI
    ,MXVEN.SECTION_NAME        SIRE_B
    ,MXVEN.CHARGE_NAME         SIRE_T
    ,MXVEN.FAX                 SIRE_FX
    ,INS.TAX_RATE              TAX
    ,VEN.NAME                  SIRE_NM
    ,TO_CHAR(TO_DATE(:REC_DATE_TO,'YYYY/MM/DD'),'YYYY') || '年' ||
     TO_CHAR(TO_DATE(:REC_DATE_TO,'YYYY/MM/DD'),'MM')   || '月' T_SIME
    ,TO_CHAR(HIST.REC_DATE,'YYYY/MM/DD')  TYMD
    ,TO_CHAR(HIST.REC_DATE,'YYYYMMDD')    REC_DATE
    ,TO_CHAR(HIST.REC_DATE,'MM')          TUKI
    ,TO_CHAR(HIST.REC_DATE,'DD')          HI
    -- [2010/07/21]Mod 仕様変更    ,HIST.ITEM                 HINB_CD
    -- [2014/05/15]Mod start 2.0次
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
       THEN
         C217.VEN_ITEM
       ELSE
         CASE
          WHEN X107.CODE_KEY2 IS NULL
            THEN HIST.ITEM
          WHEN X107.CODE_KEY2 IS NOT NULL
            THEN REPLACE(HIST.ITEM,'-','')
         END
     END AS                    HINB_CD
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
       THEN
         C217.VEN_REVISION
       ELSE
         HIST.REVISION
     END                       HANS
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
       THEN
         C217.VEN_ITEM_DESCRIPTION
       ELSE
         ITEM.DESCRIPTION
     END                       HINB_NM
    -- [2014/05/15]Mod end   2.0次
    ,HIST.BUY_QTY * DECODE(HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1) SUU
    -- [2014/05/15]Mod start 2.0次
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
       THEN
         C217.ORDER_RQT_UM
       ELSE
         HIST.BUY_UM
     END                                              TAN
    -- [2014/05/15]Mod end   2.0次
    ,HIST.BUY_UNIT_PRICE                              TANK
    ,HIST.BUY_AMT * DECODE(HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1) KIN
    -- [2010/09/30]add 未反映項目追加 start
    ,TO_CHAR(TO_DATE(:REC_DATE_TO,'YYYY/MM/DD'),'YYYYMM') YM
    ,DECODE(:DIRECT_DIV,'Y','直材','間材') MAT_TYPE
    -- [2010/09/30]add 未反映項目追加 end
    FROM
    C_C205D HIST     -- 受入履歴

    INNER JOIN
    CCN CCN
    ON
    HIST.CCN = CCN.CCN

    INNER JOIN
    MAS_LOC MAS_LOC
    ON
    HIST.CCN = MAS_LOC.CCN
    AND HIST.MAS_LOC = MAS_LOC.MAS_LOC

    INNER JOIN
    C_X107D MES
    ON
    HIST.CCN = MES.CCN
    AND MES.MAS_LOC = 'ALL'
    AND MES.CODE_KEY1 = 'PURCHASE_AMOUNT_REPORT'
    AND MES.CODE_KEY2 = 'COMMENT'

    INNER JOIN
    VEN_LOC VEN      -- 仕入先マスタ
    ON
    HIST.VENDOR  = VEN.VENDOR
    AND HIST.PUR_LOC = VEN.VEN_LOC

    -- [2010/09/30]add 未反映項目追加 start
    INNER JOIN
    ITCCNADD ITC     -- 品目マスタ情報
    ON
    HIST.CCN  = ITC.CCN
    AND HIST.ITEM = ITC.ITEM
    AND HIST.REVISION  = ITC.REVISION
    AND ITC.CUST_SUPPLIED != 'Y'
    -- [2010/09/30]add 未反映項目追加 end
    
    INNER JOIN
    C_A107D MXVEN    -- 外付仕入先マスタ
    ON
    VEN.VENDOR   = MXVEN.VENDOR
    AND VEN.VEN_LOC  = MXVEN.VEN_LOC

    INNER JOIN
    ITEM             -- 品目カタログ
    ON
    HIST.ITEM     = ITEM.ITEM
    AND HIST.REVISION = ITEM.REVISION
    
    --[2010/07/21]Mod 仕様変更
    LEFT JOIN
    C_X107D X107     -- 汎用マスタ
    ON
        X107.CCN = HIST.CCN
    AND X107.MAS_LOC = 'ALL'
    AND X107.CODE_KEY1 = 'ITEM_DIVISION_CODE'
    AND X107.CODE_KEY2 = ITEM.DIVISION

    INNER JOIN
    C_A105D A105     -- 外付品目マスタ
    ON
        HIST.CCN = A105.CCN
    AND HIST.ITEM = A105.ITEM
    AND HIST.REVISION = A105.REVISION
    AND A105.DIRECT_DIV = :DIRECT_DIV

    --[2014/05/15]Add start 2.0次
    LEFT JOIN
    C_C202D C202     -- 外付けPO
    ON
        HIST.CCN = C202.PUR_CCN
    AND HIST.ORDER_NUM = C202.PO_NUM
    AND HIST.ORDER_LINE = C202.PO_LINE

    LEFT JOIN
    C_C217D C217     -- 外付けPO非在庫品
    ON
        HIST.CCN = C217.PUR_CCN
    AND HIST.ORDER_NUM = C217.PO_NUM
    AND HIST.ORDER_LINE = C217.PO_LINE
    --[2014/05/15]Add end

    INNER JOIN (

    --副問合せ
    SELECT
    IN_HIST.CCN
    ,IN_HIST.VENDOR
    ,IN_HIST.PUR_LOC
    ,SUM(IN_HIST.BUY_AMT * DECODE(IN_HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1) ) BUY_AMT
    ,SUM(IN_HIST.BUY_AMT * DECODE(IN_HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1) * RATE.AMT1) / 100 VAT_AMT
    ,AVG(RATE.AMT1) / 100 TAX_RATE
    FROM C_C205D IN_HIST -- 受入履歴
    INNER JOIN (

    --消費税レートの最新だけ取得する
    SELECT
    CCN
    ,VAT
    ,VAT_EFF_BEG_DATE
    ,AMT1
    ,RANK() OVER (PARTITION BY CCN,VAT ORDER BY VAT_EFF_BEG_DATE DESC) RANK1
    FROM
    VAT_RATE            -- 消費税レート

    ) RATE
    ON
    IN_HIST.CCN = RATE.CCN
    WHERE
    RATE.VAT = 'JVAT'
    AND RATE.RANK1 = 1
    AND RATE.VAT_EFF_BEG_DATE &lt;= IN_HIST.REC_DATE
    --[2010/10/21]Mod 仕様変更 start
        GROUP BY
            IN_HIST.CCN
           ,IN_HIST.VENDOR
           ,IN_HIST.PUR_LOC
    --副問合せ ここまで

        ) INS
        ON
            HIST.CCN     = INS.CCN
        AND HIST.VENDOR  = INS.VENDOR
        AND HIST.PUR_LOC = INS.PUR_LOC
    --[2010/10/21]Mod 仕様変更 end

    WHERE
          HIST.CCN = :CCN
      #conditions#
      AND HIST.REC_DATE &gt;= :REC_DATE_FROM
      AND HIST.REC_DATE &lt;= :REC_DATE_TO
    --[2010/10/21]Mod 仕様変更 start
    ORDER BY
        HIST.CCN
       ,HIST.VENDOR
       ,HIST.REC_DATE
--[2010/11/15] Add       ,HIST.PEVE_ORDER_NUM
       ,TRIM(HIST.ORDER_NUM)
       ,HIST.ITEM || HIST.REVISION
       ,HIST.BUY_QTY * DECODE(HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1)
       ,HIST.BUY_UM
       ,HIST.BUY_UNIT_PRICE
       ,HIST.BUY_AMT * DECODE(HIST.IN_OUT_CODE,'4',-1,'12',-1,'22',-1,1)
    --[2010/10/21]Mod 仕様変更 end
  </Query>

<!-- 
*************************************************************************
Summary:
Author:
************************************************************************** 
-->
<Query id="">
</Query>


</Sql>