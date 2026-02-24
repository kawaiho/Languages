/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C218D.       *
 *                                                                     *
 *  Creation Date: 04/11/14  Time: 17:02:11  Oper: SYS  Term: TY000234 *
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
spool ../usersql/c_c218d.log
/*  Drop primary key for table C_C218D  */
alter table GLOVIA.C_C218D
    drop primary key cascade
;
/*  Drop pk index for table C_C218D  */
drop index PK_C_C218D
;
create table GLOVIA.C_C218D
    ( ORDER_RQT_ID         varchar2(12)    default ' ' not null,
      BRANCH_NO            varchar2(6)     default ' ' not null,
      RQT_NO               varchar2(20)    default ' ',
      MAS_LOC              varchar2(3)     default ' ',
      ITEM                 varchar2(30)    default ' ',
      REVISION             varchar2(6)     default ' ',
      VEN_ITEM             varchar2(30)    default ' ',
      VEN_ITEM_DESCRIPTION varchar2(50)    default ' ',
      PRJ_CODE             varchar2(12)    default ' ',
      BUDGET_GROUP         varchar2(8)     default ' ',
      BUYER                varchar2(4)     default ' ',
      VENDOR               varchar2(10)    default ' ',
      UM                   varchar2(2)     default ' ',
      AGC                  varchar2(4)     default ' ',
      QTY_ORD              number(15,4)    default 0,
      REQD_DATE            date,
      UNIT_PRICE           number(15,4)    default 0,
      ORD_AMT              number(13,2)    default 0,
      DATE_PLACED          date,
      MAKER                varchar2(20)    default ' ',
      REMARKS              varchar2(20)    default ' ',
      CCN                  varchar2(6)     default ' ',
      ORDER_NO             varchar2(20)    default ' ',
      RES_CODE             varchar2(5)     default ' ',
      PROC_ID              varchar2(20)    default ' ',
      PROC_DATE            date,
      DELV_DATE            date,
      WF_SUBMIT_DAY        date,
      WF_COMMIT_DAY        date,
      MANAGE_CLASS         varchar2(4)     default ' ',
      ACCOUNT_TITLE        varchar2(20)    default ' ',
      ACCOUNT_LINK_DATE    date,
      ACC_RECOGNIZE_DATE   date,
      ACC_CNG_FLG          varchar2(1)     default ' ',
      APPROVAL_NO          varchar2(10)    default ' ',
      SEGMENT              varchar2(10)    default ' ',
      TAX_KBN              varchar2(2)     default ' ',
      USER_ALPHA1          varchar2(10)    default ' ',
      USER_ALPHA2          varchar2(20)    default ' ',
      USER_ALPHA3          varchar2(30)    default ' ',
      USER_NUM1            number(11,4)    default 0,
      USER_NUM2            number(13,4)    default 0,
      USER_NUM3            number(15,4)    default 0,
      USER_DATE            date,
      USER_TIME            varchar2(6)     default ' ',
      LOCK_DATE            date,
      LOCK_TIME            varchar2(6)     default ' ',
      INSERT_DTM           varchar2(19)    default ' ',
      INSERT_PROGRAM       varchar2(30)    default ' ',
      INSERT_ID            varchar2(20)    default ' ',
      UPDATE_DTM           varchar2(19)    default ' ',
      UPDATE_PROGRAM       varchar2(30)    default ' ',
      UPDATE_ID            varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_C218D  */
alter table GLOVIA.C_C218D
    add constraint PK_C_C218D primary key
           ( ORDER_RQT_ID,
             BRANCH_NO )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_C218D  */
comment on table C_C218D is
'    íçï∂àÀóäÉfÅ[É^ïœä∑IF'
;
comment on column C_C218D.ORDER_RQT_ID is
'[Help=     Order Request ID ]
[Heading=     Order Request ID ]
[Short=     ORDER REQ ID ]
[Paging=     ORDER REQ ID ]'
;
comment on column C_C218D.BRANCH_NO is
'[Help=     Branch No. ]
[Heading=     Branch No. ]
[Short=     BRANCH NO ]
[Paging=     BRANCH NO ]'
;
comment on column C_C218D.RQT_NO is
'[Help=     Request No. ]
[Heading=     Request No. ]
[Short=     REQUEST NO ]
[Paging=     REQUEST NO ]'
;
comment on column C_C218D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_C218D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_C218D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_C218D.VEN_ITEM is
'[Help=     Suppliers Item Identification ]
[Heading=     Vendor Item ]
[Short=     Ven Item ]
[Paging=     Ven Item ]'
;
comment on column C_C218D.VEN_ITEM_DESCRIPTION is
'[Help=     Vendor Item Description ]
[Heading=     Vendor Item Desc ]
[Short=     VEN ITM DESC ]
[Paging=     VEN ITM DESC ]'
;
comment on column C_C218D.PRJ_CODE is
'[Help=     Project Code ]
[Heading=     Project Code ]
[Short=     PROJECT CD ]
[Paging=     PROJECT CD ]'
;
comment on column C_C218D.BUDGET_GROUP is
'[Help=     Budget Group ]
[Heading=     Budget group ]
[Short=     Bdgt Grp ]
[Paging=     Bdgt Grp ]'
;
comment on column C_C218D.BUYER is
'[Help=     Buyer Code ]
[Heading=     Buyer ]
[Short=     Buyer ]
[Paging=     Buyer ]'
;
comment on column C_C218D.VENDOR is
'[Help=     Supplier Identification ]
[Heading=     Vendor ]
[Short=     Vendor ]
[Paging=     Vendor ]'
;
comment on column C_C218D.UM is
'[Help=     Unit of Measure (UM) ]
[Heading=     UM ]
[Short=     UM ]
[Paging=     UM ]'
;
comment on column C_C218D.AGC is
'[Help=     Accounting Group Code (AGC) ]
[Heading=     AGC ]
[Short=     AGC ]
[Paging=     AGC ]'
;
comment on column C_C218D.QTY_ORD is
'[Help=     Quantity of Order ]
[Heading=     Qty Order ]
[Short=     QTY ORDER ]
[Paging=     QTY ORDER ]'
;
comment on column C_C218D.REQD_DATE is
'[Help=     Date Required ("ASAP", "ADV" or a valid  Date) ]
[Heading=     Date Required ]
[Short=     Date Reqd ]
[Paging=     Date Reqd ]'
;
comment on column C_C218D.UNIT_PRICE is
'[Help=     Item Unit Price ]
[Heading=     Unit Price ]
[Short=     Unit Price ]
[Paging=     Unit Price ]'
;
comment on column C_C218D.ORD_AMT is
'[Help=     Order Amount ]
[Heading=     Order Amount ]
[Short=     Order Amt ]
[Paging=     Order Amt ]'
;
comment on column C_C218D.DATE_PLACED is
'[Help=     Date Placed ]
[Heading=     Date Placed ]
[Short=     Date Placed ]
[Paging=     Date Placed ]'
;
comment on column C_C218D.MAKER is
'[Help=     Maker ]
[Heading=     Maker ]
[Short=     MAKER ]
[Paging=     MAKER ]'
;
comment on column C_C218D.REMARKS is
'[Help=     Remarks ]
[Heading=     Remarks ]
[Short=     Remarks ]
[Paging=     Remarks ]'
;
comment on column C_C218D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_C218D.ORDER_NO is
'[Help=     Order No. ]
[Heading=     Order No. ]
[Short=      ]
[Paging=      ]'
;
comment on column C_C218D.RES_CODE is
'[Help=     Result Code ]
[Heading=     Result Code ]
[Short=     RESLT CD ]
[Paging=     RESLT CD ]'
;
comment on column C_C218D.PROC_ID is
'[Help=     Process ID ]
[Heading=     Process ID ]
[Short=     Proc ID ]
[Paging=     Proc ID ]'
;
comment on column C_C218D.PROC_DATE is
'[Help=     Processing Date ]
[Heading=     Processing Date ]
[Short=     PROCSSNG DTE ]
[Paging=     PROCSSNG DTE ]'
;
comment on column C_C218D.DELV_DATE is
'[Help=     Delivery Date ]
[Heading=     Delivery Date ]
[Short=     Deliv Dte ]
[Paging=     Deliv Dte ]'
;
comment on column C_C218D.WF_SUBMIT_DAY is
'[Help=     W/F Submit Day ]
[Heading=     W/F Submit Day ]
[Short=     W/F SUBMIT DAY ]
[Paging=     W/F SUBMIT DAY ]'
;
comment on column C_C218D.WF_COMMIT_DAY is
'[Help=     W/F Commit Day ]
[Heading=     W/F Commit Day ]
[Short=     W/F COMM DAY ]
[Paging=     W/F COMM DAY ]'
;
comment on column C_C218D.MANAGE_CLASS is
'[Help=     Manage Class ]
[Heading=     Manage Class ]
[Short=     MANAGE CLS ]
[Paging=     MANAGE CLS ]'
;
comment on column C_C218D.ACCOUNT_TITLE is
'[Help=     Account Title ]
[Heading=     Account Title ]
[Short=     ACCT TITL ]
[Paging=     ACCT TITL ]'
;
comment on column C_C218D.ACCOUNT_LINK_DATE is
'[Help=     Account Link Date ]
[Heading=     Account Link Date ]
[Short=     ACCT LINK DTE ]
[Paging=     ACCT LINK DTE ]'
;
comment on column C_C218D.ACC_RECOGNIZE_DATE is
'[Help=     Account Recognize Date ]
[Heading=     Account Recognize Date ]
[Short=     ACCT RECOGNIZE DTE ]
[Paging=     ACCT RECOGNIZE DTE ]'
;
comment on column C_C218D.ACC_CNG_FLG is
'[Help=     Account Change Flag ]
[Heading=     Account Change Flag ]
[Short=     ACCT CHG FLG ]
[Paging=     ACCT CHG FLG ]'
;
comment on column C_C218D.APPROVAL_NO is
'[Help=     Approval No. ]
[Heading=     Approval No. ]
[Short=     APPROVAL NO ]
[Paging=     APPROVAL NO ]'
;
comment on column C_C218D.SEGMENT is
'[Help=     Segment ]
[Heading=     Segment ]
[Short=     SEGMENT ]
[Paging=     SEGMENT ]'
;
comment on column C_C218D.TAX_KBN is
'[Help=     Tax KUBUN ]
[Heading=     Tax KUBUN ]
[Short=     TX KUBUN ]
[Paging=     TX KUBUN ]'
;
comment on column C_C218D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C218D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C218D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C218D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C218D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C218D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C218D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C218D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C218D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C218D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C218D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C218D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C218D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C218D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C218D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C218D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
