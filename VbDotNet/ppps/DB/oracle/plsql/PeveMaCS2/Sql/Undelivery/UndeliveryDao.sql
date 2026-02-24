<?xml version="1.0" encoding="utf-8" ?> 
<Sql>

<!-- 
*************************************************************************
Summary:未納入一覧検索
Author:GSC/T.Akiyama
************************************************************************** 
-->
<Query id="SelectUndelivery">
    SELECT
    :KAI_CD                  KAI_CD              /* 会社コード */
    ,:KAI_NM                 KAI_NM              /* 会社名 */
    ,:PRINT_NM               PRINT_NM            /* 印刷者 */
    ,:SYMD                   SYMD                /* 印刷日時 */
    ,:TYMD                   TYMD                /* 対象日 */
    ,TO_CHAR(PO.REQD_DATE,'MM/DD') HYMD          /* 搬入日 */
    ,MAS_LOC.MAS_LOC         MLOC_CD             /* マスタＬＯＣ */
    ,MAS_LOC.MLOC_DESC       MLOC_NM             /* マスタＬＯＣ名 */
    ,BUYER.BUYER             CHOT_CD             /* 調達担当 */
    ,BUYER.NAME              CHOT_NM             /* 調達担当名 */
    ,X113.BUDGET_GROUP       YTAN_CD             /* 予算単位コード */
    ,X113.BUDGET_GROUP_NAME  YTAN_NM             /* 予算単位 */
    ,C204.ORDER_ISSUE_NO     CYU_HNO             /* 注文書発行Ｎｏ */
    ,PO.PO_NUM               CYU_NO              /* 注文Ｎｏ */
    ,VEN_LOC.VENDOR          SIRE_CD             /* 仕入先コード */
    ,VEN_LOC.NAME            SIRE_NM             /* 仕入先 */
    --[2014/05/14] Mod start 2.0次
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
          THEN C217.VEN_ITEM
          ELSE PO.ITEM
     END                     HINB_CD             /* 品番 */
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
          THEN C217.VEN_REVISION
          ELSE PO.REVISION
     END                     HANS                /* 版数 */
    ,CASE SUBSTR(C202.USER_ALPHA1,1,1) WHEN 'Y'
          THEN C217.VEN_ITEM_DESCRIPTION
          ELSE ITEM.DESCRIPTION
     END                     HINB_NM             /* 品名 */
    --[2014/05/14] Mod end  2.0次
    ,PO.QTY_ORD              HACYUS              /* 発注数 */
    ,PO.QTY_REC              UKEIRS              /* 受入数 */
    ,PO.QTY_ORD - PO.QTY_REC ZANS                /* 残数 */
    ,PO.PO_LINE                           PO_LINE                       /* 購買ライン */
    ,PO.USER_ALPHA1                       USER_ALPHA1                   /* ユーザ文字1(予算単位) */
    ,C202.ORDER_ISSUE_NO_LOW              ORDER_ISSUE_NO_LOW            /* 注文書発行No下部 */
    ,TO_CHAR(C202.ORDER_ISSUE_NO_BRANCH)           ORDER_ISSUE_NO_BRANCH         /* 注文書発行No枝番 */
    FROM
    PO PO

    INNER JOIN
    (
    C_C202D C202

--[2010/07/23]Mod    INNER JOIN
    LEFT JOIN
    C_C204D C204
    ON
    C202.ORDER_ISSUE_NO = C204.ORDER_ISSUE_NO
    AND C202.ORDER_ISSUE_NO_LOW = C204.ORDER_ISSUE_NO_LOW
    AND C202.ORDER_ISSUE_NO_BRANCH = C204.ORDER_ISSUE_NO_BRANCH
    )
    ON PO.PUR_CCN = C202.PUR_CCN AND PO.PO_NUM = C202.PO_NUM AND PO.PO_LINE = C202.PO_LINE
    
--[2014/05/14] Add start 2.0次
    LEFT JOIN
    C_C217D C217
    ON  C217.PUR_CCN = PO.PUR_CCN
    AND C217.PO_NUM = PO.PO_NUM
    AND C217.PO_LINE = PO.PO_LINE
--[2014/05/14] Add end  2.0次

    INNER JOIN
    (
    PO_HDR PO_HDR

    INNER JOIN
    VEN_LOC VEN_LOC
    ON PO_HDR.VENDOR = VEN_LOC.VENDOR

    INNER JOIN
    BUYER BUYER
    ON PO_HDR.PUR_CCN = BUYER.PUR_CCN AND PO_HDR.BUYER = BUYER.BUYER

    )
    ON PO_HDR.PUR_CCN = C202.PUR_CCN AND PO_HDR.PO_NUM = C202.PO_NUM

    INNER JOIN
    C_X113D X113
    ON PO.PUR_CCN = X113.CCN AND SUBSTR(PO.USER_ALPHA1,1,8) = X113.BUDGET_GROUP

    INNER JOIN
    MAS_LOC MAS_LOC
    ON PO.PUR_CCN = MAS_LOC.CCN AND PO.MAS_LOC = MAS_LOC.MAS_LOC

    INNER JOIN
    ITEM_CCN IC
    ON PO.PUR_CCN = IC.CCN AND PO.ITEM = IC.ITEM AND PO.REVISION = IC.REVISION

    INNER JOIN
    ITEM ITEM
    ON PO.ITEM = ITEM.ITEM AND PO.REVISION = ITEM.REVISION

    WHERE
    PO.REQD_DATE &lt;= TO_DATE(:REQD_DATE,'YYYY/MM/DD')
    AND PO.CLOSED_DATE IS NULL
    #conditions#
        ORDER BY
    PO.PUR_CCN
    ,PO.MAS_LOC
    ,PO.REQD_DATE
    ,SUBSTR(PO.USER_ALPHA1,1,8)
    ,PO.ITEM
    ,PO.REVISION
    ,PO_HDR.VENDOR
    ,PO_HDR.BUYER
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
