/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_V603D.       *
 *                                                                     *
 *  Creation Date: 04/07/14  Time: 09:45:23  Oper: SYS  Term: TY000143 *
 *                                                                     *
 *  System Identifier: PROD  User ID: GLOVIA                           *
 *                                                                     *
 ***********************************************************************
 *                                                                     *
 *              Copyright (c) 2006 GLOVIA International LLC.           *
 *                        All rights reserved.                         *
 ***********************************************************************/
set term off
set feedback off
spool ../usersql/c_v603d.log
/*  Drop primary key for table C_V603D  */
alter table GLOVIA.C_V603D
    drop primary key cascade
;
/*  Drop pk index for table C_V603D  */
drop index PK_C_V603D
;
create table GLOVIA.C_V603D
    ( MESSAGE_ID            varchar2(20)    default ' ' not null,
      PROC_LINE             varchar2(3)     default ' ' not null,
      UPD_MODE              varchar2(1)     default ' ',
      PUR_CCN               varchar2(6)     default ' ',
      PO_NUM                varchar2(20)    default ' ',
      PO_LINE               varchar2(4)     default ' ',
      PO_DEL_NUM            varchar2(3)     default ' ',
      DELV_NUM              varchar2(3)     default ' ',
      MAS_LOC               varchar2(3)     default ' ',
      BUDGET_GROUP          varchar2(8)     default ' ',
      BUYER                 varchar2(4)     default ' ',
      ITEM                  varchar2(30)    default ' ',
      REVISION              varchar2(6)     default ' ',
      VENDOR                varchar2(10)    default ' ',
      PUR_LOC               varchar2(6)     default ' ',
      UM                    varchar2(2)     default ' ',
      ACM_QTY               number(15,4)    default 0,
      DELV_LOC              varchar2(8)     default ' ',
      DELV_BIN              varchar2(8)     default ' ',
      QTY_ORD               number(15,4)    default 0,
      REQD_DATE             date,
      UNIT_PRICE            number(15,4)    default 0,
      START_EFF_DATE        date,
      END_EFF_DATE          date,
      ORD_AMT               number(13,2)    default 0,
      DATE_PLACED           date,
      COMP_DATE             date,
      CLOSED_DATE           date,
      QTY_REC               number(15,4)    default 0,
      REMARKS               varchar2(20)    default ' ',
      PO_TYPE               varchar2(4)     default ' ',
      CHG_DIV_NEW           varchar2(2)     default ' ',
      ORDER_ISSUE_NO        varchar2(20)    default ' ',
      ORDER_ISSUE_NO_LOW    varchar2(5)     default ' ',
      ORDER_ISSUE_NO_BRANCH number(4,0)     default 0,
      REASON_MEMO           varchar2(40)    default ' ',
      PO_CHG_DIV            varchar2(2)     default ' ',
      ORDER_RQT_ID          varchar2(12)    default ' ',
      BRANCH_NO             varchar2(6)     default ' ',
      RQT_NO                varchar2(20)    default ' ',
      VEN_ITEM              varchar2(30)    default ' ',
      VEN_REVISION          varchar2(6)     default ' ',
      VEN_ITEM_DESCRIPTION  varchar2(50)    default ' ',
      PRJ_CODE              varchar2(20)    default ' ',
      AGC                   varchar2(4)     default ' ',
      ORDER_RQT_UM          varchar2(2)     default ' ',
      MAKER                 varchar2(20)    default ' ',
      RQT_SOURCE            varchar2(1)     default ' ',
      EMAINTE               varchar2(1)     default ' ',
      RES_CODE              varchar2(5)     default ' ',
      USER_ALPHA1           varchar2(10)    default ' ',
      USER_ALPHA2           varchar2(20)    default ' ',
      USER_ALPHA3           varchar2(30)    default ' ',
      USER_NUM1             number(11,4)    default 0,
      USER_NUM2             number(13,4)    default 0,
      USER_NUM3             number(15,4)    default 0,
      USER_DATE             date,
      USER_TIME             varchar2(6)     default ' ',
      LOCK_DATE             date,
      LOCK_TIME             varchar2(6)     default ' ',
      INSERT_DTM            varchar2(19)    default ' ',
      INSERT_PROGRAM        varchar2(30)    default ' ',
      INSERT_ID             varchar2(20)    default ' ',
      UPDATE_DTM            varchar2(19)    default ' ',
      UPDATE_PROGRAM        varchar2(30)    default ' ',
      UPDATE_ID             varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_V603D  */
alter table GLOVIA.C_V603D
    add constraint PK_C_V603D primary key
           ( MESSAGE_ID,
             PROC_LINE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_V603D  */
comment on table C_V603D is
'    PO Add/Change Info Bus and Task I/F File'
;
comment on column C_V603D.MESSAGE_ID is
'[Help=     Message ID ]
[Heading=     Message ID ]
[Short=     Msg ID ]
[Paging=     Msg ID ]'
;
comment on column C_V603D.PROC_LINE is
'[Help=     Processing Line ]
[Heading=     Proc Line ]
[Short=     Proc Line ]
[Paging=     Proc Line ]'
;
comment on column C_V603D.UPD_MODE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.PUR_CCN is
'[Help=     Purchasing Corporation Control Number for Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_V603D.PO_NUM is
'[Help=     Purchase Order Number ]
[Heading=     Purchase Order ]
[Short=     PO ]
[Paging=     PO ]'
;
comment on column C_V603D.PO_LINE is
'[Help=     Purchase Order Line Number ]
[Heading=     Line ]
[Short=     Line ]
[Paging=     Line ]'
;
comment on column C_V603D.PO_DEL_NUM is
'[Help=     Delivery Number ]
[Heading=     Del ]
[Short=     Del ]
[Paging=     Del ]'
;
comment on column C_V603D.DELV_NUM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_V603D.BUDGET_GROUP is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.BUYER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_V603D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_V603D.VENDOR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.PUR_LOC is
'[Help=     Purchasing Location for the Supplier ]
[Heading=     Location ]
[Short=     Location ]
[Paging=     Location ]'
;
comment on column C_V603D.UM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.ACM_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.DELV_BIN is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.QTY_ORD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.REQD_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.UNIT_PRICE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.START_EFF_DATE is
'[Help=     Start Effective Date for Set of Prices ]
[Heading=     Start Eff Date ]
[Short=     Strt Eff Dte ]
[Paging=     Strt Eff Dte ]'
;
comment on column C_V603D.END_EFF_DATE is
'[Help=     End Effective Date For Set of Prices ]
[Heading=     End Eff Date ]
[Short=     End Eff Dte ]
[Paging=     End Eff Dte ]'
;
comment on column C_V603D.ORD_AMT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.DATE_PLACED is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.COMP_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.CLOSED_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.QTY_REC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_V603D.REMARKS is
'[Help=     Remarks ]
[Heading=     Remarks ]
[Short=     Remarks ]
[Paging=     Remarks ]'
;
comment on column C_V603D.PO_TYPE is
'[Help=     Purchase Order Type Code ]
[Heading=     PO Type ]
[Short=     PO Typ ]
[Paging=     PO Typ ]'
;
comment on column C_V603D.CHG_DIV_NEW is
'[Help=     Change Division Code New ]
[Heading=     Chg Div New ]
[Short=     Chg Div New ]
[Paging=     Chg Div New ]'
;
comment on column C_V603D.ORDER_ISSUE_NO is
'[Help=     Order Issue No. ]
[Heading=     Order Issue No ]
[Short=     Order Iss No ]
[Paging=     Order Iss No ]'
;
comment on column C_V603D.ORDER_ISSUE_NO_LOW is
'[Help=     Order Issue No Low ]
[Heading=     Order Issue No Low ]
[Short=     Order Iss No Low ]
[Paging=     Order Iss No Low ]'
;
comment on column C_V603D.ORDER_ISSUE_NO_BRANCH is
'[Help=     Order Issue No Branch ]
[Heading=     Order Issue No Branch ]
[Short=     Order Iss No Brnch ]
[Paging=     Order Iss No Brnch ]'
;
comment on column C_V603D.REASON_MEMO is
'[Help=     Reason Memo ]
[Heading=     Reason Memo ]
[Short=     Reas Memo ]
[Paging=     Reas Memo ]'
;
comment on column C_V603D.PO_CHG_DIV is
'[Help=     PO Change Division Code ]
[Heading=     PO Chg Div ]
[Short=     PO CHG DIV ]
[Paging=     PO CHG DIV ]'
;
comment on column C_V603D.ORDER_RQT_ID is
'[Help=     Order Request ID ]
[Heading=     Order Request ID ]
[Short=     ORDER REQ ID ]
[Paging=     ORDER REQ ID ]'
;
comment on column C_V603D.BRANCH_NO is
'[Help=     Branch No. ]
[Heading=     Branch No. ]
[Short=     BRANCH NO ]
[Paging=     BRANCH NO ]'
;
comment on column C_V603D.RQT_NO is
'[Help=     Request No. ]
[Heading=     Request No. ]
[Short=     REQUEST NO ]
[Paging=     REQUEST NO ]'
;
comment on column C_V603D.VEN_ITEM is
'[Help=     Suppliers Item Identification ]
[Heading=     Vendor Item ]
[Short=     Ven Item ]
[Paging=     Ven Item ]'
;
comment on column C_V603D.VEN_REVISION is
'[Help=     Vendor"s Item Revision identification/number (Ven Itm Rev) ]
[Heading=     Vendor Revision ]
[Short=     Revision ]
[Paging=     Revision ]'
;
comment on column C_V603D.VEN_ITEM_DESCRIPTION is
'[Help=     Vendor Item Description ]
[Heading=     Vendor Item Description ]
[Short=     Ven Itm Desc ]
[Paging=     Ven Itm Desc ]'
;
comment on column C_V603D.PRJ_CODE is
'[Help=     Project Code ]
[Heading=     Project Code ]
[Short=     PROJECT CD ]
[Paging=     PROJECT CD ]'
;
comment on column C_V603D.AGC is
'[Help=     Accounting Group Code (AGC) ]
[Heading=     AGC ]
[Short=     AGC ]
[Paging=     AGC ]'
;
comment on column C_V603D.ORDER_RQT_UM is
'[Help=     Order Request UM ]
[Heading=     Order Request UM ]
[Short=     ORDER REQUEST UM ]
[Paging=     ORDER REQUEST UM ]'
;
comment on column C_V603D.MAKER is
'[Help=     Maker ]
[Heading=     Maker ]
[Short=     MAKER ]
[Paging=     MAKER ]'
;
comment on column C_V603D.RQT_SOURCE is
'[Help=     Request Source ]
[Heading=     Request Source ]
[Short=     REQUEST SRC ]
[Paging=     REQUEST SRC ]'
;
comment on column C_V603D.EMAINTE is
'[Help=     Entire Maintenance Flag ]
[Heading=     Entire Maintenance ]
[Short=     E-MAINTE ]
[Paging=     E-MAINTE ]'
;
comment on column C_V603D.RES_CODE is
'[Help=     Result Code (Space for O.K. or Error Message ID for Invalidation) ]
[Heading=     Res code ]
[Short=     Res CD ]
[Paging=     Res CD ]'
;
comment on column C_V603D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_V603D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_V603D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_V603D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_V603D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_V603D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_V603D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_V603D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_V603D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_V603D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_V603D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_V603D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_V603D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_V603D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_V603D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_V603D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
