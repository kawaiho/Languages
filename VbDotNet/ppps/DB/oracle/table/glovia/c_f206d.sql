/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F206D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:17:55  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_f206d.log
/*  Drop primary key for table C_F206D  */
alter table GLOVIA.C_F206D
    drop primary key cascade
;
create table GLOVIA.C_F206D
    ( CCN                    varchar2(6)     default ' ' not null,
      YEAR_MONTH             varchar2(6)     default ' ' not null,
      BUDGET_GROUP           varchar2(8)     default ' ' not null,
      ITEM                   varchar2(30)    default ' ' not null,
      REVISION               varchar2(6)     default ' ' not null,
      FISCAL_YEAR            number(4,0)     default 0,
      BUDGET_GROUP_NAME      varchar2(50)    default ' ',
      MAS_LOC                varchar2(3)     default ' ',
      MLOC_DESC              varchar2(50)    default ' ',
      ZONE_CD                varchar2(4)     default ' ',
      ZONE_NAME              varchar2(50)    default ' ',
      ITEM_DESCRIPTION       varchar2(50)    default ' ',
      POPULAR_NAME           varchar2(50)    default ' ',
      UM                     varchar2(2)     default ' ',
      BATTERY_TYPE           varchar2(4)     default ' ',
      STD_DIRECT_MAT_COST    number(15,4)    default 0,
      STD_DIRECT_LAB_COST    number(15,4)    default 0,
      STD_MFG_OH_COST        number(15,4)    default 0,
      STD_COST               number(15,4)    default 0,
      ACT_DIRECT_MAT_COST    number(15,4)    default 0,
      ACT_DIRECT_LAB_COST    number(15,4)    default 0,
      ACT_MFG_OH_COST        number(15,4)    default 0,
      ACT_COST               number(15,4)    default 0,
      LASTMON_STOCK_QTY      number(13,4)    default 0,
      TOTAL_PROD_QTY         number(13,4)    default 0,
      ACCEPTANCE_QTY         number(13,4)    default 0,
      QUALITY_LOSS_QTY       number(13,4)    default 0,
      FUNCTION_LOSS_QTY      number(13,4)    default 0,
      DEFECT_QTY             number(13,4)    default 0,
      LOSS_DEFECT_QTY_SUM    number(13,4)    default 0,
      TRANS_ISSUE_QTY        number(13,4)    default 0,
      MOVE_ISSUE_QTY         number(13,4)    default 0,
      DELIVERY_QTY           number(13,4)    default 0,
      CONSUMPTION            number(13,4)    default 0,
      GOOD_PROD_QTY          number(13,4)    default 0,
      THEORY_STOCK_QTY       number(13,4)    default 0,
      RESERVE_STOCK_QTY      number(13,4)    default 0,
      GOOD_STOCK_QTY         number(13,4)    default 0,
      QTY_DIFF               number(13,4)    default 0,
      LOSS_RATE              number(15,4)    default 0,
      DEFECT_RATE            number(15,4)    default 0,
      LASTMON_STOCK_AMT_DIFF number(16,2)    default 0,
      LASTMON_STOCK_AMT      number(16,2)    default 0,
      TOTAL_PROD_AMT         number(16,2)    default 0,
      ACCEPTANCE_AMT         number(16,2)    default 0,
      QUALITY_LOSS_AMT       number(16,2)    default 0,
      FUNCTION_LOSS_AMT      number(16,2)    default 0,
      DEFECT_AMT             number(16,2)    default 0,
      LOSS_DEFECT_AMT_SUM    number(16,2)    default 0,
      TRANS_ISSUE_AMT        number(16,2)    default 0,
      MOVE_ISSUE_AMT         number(16,2)    default 0,
      DELIVERY_AMT           number(16,2)    default 0,
      CONSUMPTION_AMT        number(16,2)    default 0,
      GOOD_PROD_AMT          number(16,2)    default 0,
      THEORY_STOCK_AMT       number(16,2)    default 0,
      RESERVE_STOCK_AMT      number(16,2)    default 0,
      GOOD_STOCK_AMT         number(16,2)    default 0,
      AMT_DIFF               number(16,2)    default 0,
      DISP_ORDER             number(5,0)     default 0,
      USER_ALPHA1            varchar2(10)    default ' ',
      USER_ALPHA2            varchar2(20)    default ' ',
      USER_ALPHA3            varchar2(30)    default ' ',
      USER_NUM1              number(11,4)    default 0,
      USER_NUM2              number(13,4)    default 0,
      USER_NUM3              number(15,4)    default 0,
      USER_DATE              date,
      USER_TIME              varchar2(6)     default ' ',
      LOCK_DATE              date,
      LOCK_TIME              varchar2(6)     default ' ',
      INSERT_DTM             varchar2(19)    default ' ',
      INSERT_PROGRAM         varchar2(30)    default ' ',
      INSERT_ID              varchar2(20)    default ' ',
      UPDATE_DTM             varchar2(19)    default ' ',
      UPDATE_PROGRAM         varchar2(30)    default ' ',
      UPDATE_ID              varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_F206D  */
alter table GLOVIA.C_F206D
    add constraint PK_C_F206D primary key
           ( CCN,
             YEAR_MONTH,
             BUDGET_GROUP,
             ITEM,
             REVISION )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_F206D  */
comment on table C_F206D is
'    åoóùópédä|ïié˚éx'
;
comment on column C_F206D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F206D.YEAR_MONTH is
'[Help=     Year Month ]
[Heading=     Year Month ]
[Short=     YR MO ]
[Paging=     YR MO ]'
;
comment on column C_F206D.BUDGET_GROUP is
'[Help=     Budget Group ]
[Heading=     Budget group ]
[Short=     Bdgt Grp ]
[Paging=     Bdgt Grp ]'
;
comment on column C_F206D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_F206D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_F206D.FISCAL_YEAR is
'[Help=     Fiscal Year ]
[Heading=     Fiscal Year ]
[Short=     Fiscal Yr ]
[Paging=     Fiscal Yr ]'
;
comment on column C_F206D.BUDGET_GROUP_NAME is
'[Help=     Budget Group Name ]
[Heading=     Budget group name ]
[Short=     Bdgt Grp Nm ]
[Paging=     Bdgt Grp Nm ]'
;
comment on column C_F206D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_F206D.MLOC_DESC is
'[Help=     ML Description ]
[Heading=     Description ]
[Short=     Description ]
[Paging=     Description ]'
;
comment on column C_F206D.ZONE_CD is
'[Help=     Zone Code ]
[Heading=     Zone Code ]
[Short=     ZONE CD ]
[Paging=     ZONE CD ]'
;
comment on column C_F206D.ZONE_NAME is
'[Help=     Zone Name ]
[Heading=     Zone Name ]
[Short=     ZONE NM ]
[Paging=     ZONE NM ]'
;
comment on column C_F206D.ITEM_DESCRIPTION is
'[Help=     Item Description ]
[Heading=     Desc ]
[Short=     Desc ]
[Paging=     Desc ]'
;
comment on column C_F206D.POPULAR_NAME is
'[Help=     Popular Name ]
[Heading=     Popular Name ]
[Short=     POPULAR NM ]
[Paging=     POPULAR NM ]'
;
comment on column C_F206D.UM is
'[Help=     Unit of Measure (UM) ]
[Heading=     UM ]
[Short=     UM ]
[Paging=     UM ]'
;
comment on column C_F206D.BATTERY_TYPE is
'[Help=     Battery Type ]
[Heading=     Battery Type ]
[Short=     BATTERY TYP ]
[Paging=     BATTERY TYP ]'
;
comment on column C_F206D.STD_DIRECT_MAT_COST is
'[Help=     STD Direct Material Cost ]
[Heading=     STD Direct Material Cost ]
[Short=     STD DIR MATL CST ]
[Paging=     STD DIR MATL CST ]'
;
comment on column C_F206D.STD_DIRECT_LAB_COST is
'[Help=     STD Direct Labour Cost ]
[Heading=     STD Direct Labour Cost ]
[Short=     STD DIR LABOUR CST ]
[Paging=     STD DIR LABOUR CST ]'
;
comment on column C_F206D.STD_MFG_OH_COST is
'[Help=     STD Manufacturing Overhead Cost ]
[Heading=     STD Manufacturing OH Cost ]
[Short=     STD MFG OH CST ]
[Paging=     STD MFG OH CST ]'
;
comment on column C_F206D.STD_COST is
'[Help=     STD Cost ]
[Heading=     Std Cost ]
[Short=     Std Cost ]
[Paging=     Std Cost ]'
;
comment on column C_F206D.ACT_DIRECT_MAT_COST is
'[Help=     ACT Direct Material Cost ]
[Heading=     ACT Direct Material Cost ]
[Short=     ACT DIR MATL CST ]
[Paging=     ACT DIR MATL CST ]'
;
comment on column C_F206D.ACT_DIRECT_LAB_COST is
'[Help=     ACT Direct Labour Cost ]
[Heading=     ACT Direct Labour Cost ]
[Short=     ACT DIR LABOUR CST ]
[Paging=     ACT DIR LABOUR CST ]'
;
comment on column C_F206D.ACT_MFG_OH_COST is
'[Help=     ACT Manufacturing Overhead Cost ]
[Heading=     ACT Manufacturing OH Cost ]
[Short=     ACT MFG OH CST ]
[Paging=     ACT MFG OH CST ]'
;
comment on column C_F206D.ACT_COST is
'[Help=     ACT Cost ]
[Heading=     Act Cost ]
[Short=     Act Cst ]
[Paging=     Act Cst ]'
;
comment on column C_F206D.LASTMON_STOCK_QTY is
'[Help=     Last Month Stock Quantity ]
[Heading=     Last Month Stock Qty ]
[Short=     LST MO STK QTY ]
[Paging=     LST MO STK QTY ]'
;
comment on column C_F206D.TOTAL_PROD_QTY is
'[Help=     Total Product Quantity ]
[Heading=     Total Product Qty ]
[Short=     TTL PROD QTY ]
[Paging=     TTL PROD QTY ]'
;
comment on column C_F206D.ACCEPTANCE_QTY is
'[Help=     Acceptance Quantity ]
[Heading=     Acceptance Qty ]
[Short=     ACCEPTANCE QTY ]
[Paging=     ACCEPTANCE QTY ]'
;
comment on column C_F206D.QUALITY_LOSS_QTY is
'[Help=     Quality Loss Quantity ]
[Heading=     Quality Loss Qty ]
[Short=     QLTY LOSS QTY ]
[Paging=     QLTY LOSS QTY ]'
;
comment on column C_F206D.FUNCTION_LOSS_QTY is
'[Help=     Function Loss Quantity ]
[Heading=     Function Loss Qty ]
[Short=     FUNCT LOSS QTY ]
[Paging=     FUNCT LOSS QTY ]'
;
comment on column C_F206D.DEFECT_QTY is
'[Help=     Defect Quantity ]
[Heading=     Defect Qty ]
[Short=     DEFECT QTY ]
[Paging=     DEFECT QTY ]'
;
comment on column C_F206D.LOSS_DEFECT_QTY_SUM is
'[Help=     Loss Defect Quantity Sum ]
[Heading=     Loss Defect Qty Sum ]
[Short=     LOSS DEFECT QTY SUM ]
[Paging=     LOSS DEFECT QTY SUM ]'
;
comment on column C_F206D.TRANS_ISSUE_QTY is
'[Help=     Transfer Issue Quantity ]
[Heading=     Transfer Issue Qty ]
[Short=     XFR ISS QTY ]
[Paging=     XFR ISS QTY ]'
;
comment on column C_F206D.MOVE_ISSUE_QTY is
'[Help=     Move Issue Quantity ]
[Heading=     Move Issue Qty ]
[Short=     MV ISS QTY ]
[Paging=     MV ISS QTY ]'
;
comment on column C_F206D.DELIVERY_QTY is
'[Help=     Delivery Quantity ]
[Heading=     Delivery Qty ]
[Short=     Delivery Qty ]
[Paging=     Delivery Qty ]'
;
comment on column C_F206D.CONSUMPTION is
'[Help=     Consumption ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_F206D.GOOD_PROD_QTY is
'[Help=     Good Product Quantity ]
[Heading=     Good Product Qty ]
[Short=     GOOD PROD QTY ]
[Paging=     GOOD PROD QTY ]'
;
comment on column C_F206D.THEORY_STOCK_QTY is
'[Help=     Theory Stock Quantity ]
[Heading=     Theory Stock Qty ]
[Short=     THEORY STK QTY ]
[Paging=     THEORY STK QTY ]'
;
comment on column C_F206D.RESERVE_STOCK_QTY is
'[Help=     Reserve Stock Quantity ]
[Heading=     Reserve Stock Qty ]
[Short=     RESERVE STK QTY ]
[Paging=     RESERVE STK QTY ]'
;
comment on column C_F206D.GOOD_STOCK_QTY is
'[Help=     Good Stock Quantity ]
[Heading=     Good Stock Qty ]
[Short=     GOOD STK QTY ]
[Paging=     GOOD STK QTY ]'
;
comment on column C_F206D.QTY_DIFF is
'[Help=     Quantity Difference ]
[Heading=     Qty Diff ]
[Short=     QTY DIFF ]
[Paging=     QTY DIFF ]'
;
comment on column C_F206D.LOSS_RATE is
'[Help=     Loss Rate ]
[Heading=     Loss Rate ]
[Short=     LOSS RT ]
[Paging=     LOSS RT ]'
;
comment on column C_F206D.DEFECT_RATE is
'[Help=     Defect Rate ]
[Heading=     Defect Rate ]
[Short=     DEFECT RT ]
[Paging=     DEFECT RT ]'
;
comment on column C_F206D.LASTMON_STOCK_AMT_DIFF is
'[Help=     Last Month Stock Amount Difference ]
[Heading=     Last Month Stock Amt Diff ]
[Short=     LST MO STK AMT DIFF ]
[Paging=     LST MO STK AMT DIFF ]'
;
comment on column C_F206D.LASTMON_STOCK_AMT is
'[Help=     Last Month Stock Amount ]
[Heading=     Last Month Stock Amt ]
[Short=     LST MO STK AMT ]
[Paging=     LST MO STK AMT ]'
;
comment on column C_F206D.TOTAL_PROD_AMT is
'[Help=     Total Product Amount ]
[Heading=     Total Product Amt ]
[Short=     TTL PROD AMT ]
[Paging=     TTL PROD AMT ]'
;
comment on column C_F206D.ACCEPTANCE_AMT is
'[Help=     Acceptance Amount ]
[Heading=     Acceptance Amt ]
[Short=     ACCEPTANCE AMT ]
[Paging=     ACCEPTANCE AMT ]'
;
comment on column C_F206D.QUALITY_LOSS_AMT is
'[Help=     Quality Loss Amount ]
[Heading=     Quality Loss Amt ]
[Short=     QLTY LOSS AMT ]
[Paging=     QLTY LOSS AMT ]'
;
comment on column C_F206D.FUNCTION_LOSS_AMT is
'[Help=     Function Loss Amount ]
[Heading=     Function Loss Amt ]
[Short=     FUNCT LOSS AMT ]
[Paging=     FUNCT LOSS AMT ]'
;
comment on column C_F206D.DEFECT_AMT is
'[Help=     Defect Amount ]
[Heading=     Defect Amt ]
[Short=     DEFECT AMT ]
[Paging=     DEFECT AMT ]'
;
comment on column C_F206D.LOSS_DEFECT_AMT_SUM is
'[Help=     Loss Defect Amount Sum ]
[Heading=     Loss Defect Amt Sum ]
[Short=     LOSS DEFECT AMT SUM ]
[Paging=     LOSS DEFECT AMT SUM ]'
;
comment on column C_F206D.TRANS_ISSUE_AMT is
'[Help=     Transfer Issue Amount ]
[Heading=     Transfer Issue Amt ]
[Short=     XFR ISS AMT ]
[Paging=     XFR ISS AMT ]'
;
comment on column C_F206D.MOVE_ISSUE_AMT is
'[Help=     Move Issue Amount ]
[Heading=     Move Issue Amt ]
[Short=     MV ISS AMT ]
[Paging=     MV ISS AMT ]'
;
comment on column C_F206D.DELIVERY_AMT is
'[Help=     Delivery Amount ]
[Heading=     Delivery Amt ]
[Short=     DELIV AMT ]
[Paging=     DELIV AMT ]'
;
comment on column C_F206D.CONSUMPTION_AMT is
'[Help=     Consumption Amount ]
[Heading=     Consumption Amt ]
[Short=     CONSUMPTION AMT ]
[Paging=     CONSUMPTION AMT ]'
;
comment on column C_F206D.GOOD_PROD_AMT is
'[Help=     Good Product Amount ]
[Heading=     Good Product Amt ]
[Short=     GOOD PROD AMT ]
[Paging=     GOOD PROD AMT ]'
;
comment on column C_F206D.THEORY_STOCK_AMT is
'[Help=     Theory Stock Amount ]
[Heading=     Theory Stock Amt ]
[Short=     THEORY STK AMT ]
[Paging=     THEORY STK AMT ]'
;
comment on column C_F206D.RESERVE_STOCK_AMT is
'[Help=     Reserve Stock Amount ]
[Heading=     Reserve Stock Amt ]
[Short=     RESERVE STK AMT ]
[Paging=     RESERVE STK AMT ]'
;
comment on column C_F206D.GOOD_STOCK_AMT is
'[Help=     Good Stock Amount ]
[Heading=     Good Stock Amt ]
[Short=     GOOD STK AMT ]
[Paging=     GOOD STK AMT ]'
;
comment on column C_F206D.AMT_DIFF is
'[Help=     Amount Difference ]
[Heading=     Amt Diff ]
[Short=     AMT DIFF ]
[Paging=     AMT DIFF ]'
;
comment on column C_F206D.DISP_ORDER is
'[Help=     Display Order ]
[Heading=     Display Order ]
[Short=     DISP ORDER ]
[Paging=     DISP ORDER ]'
;
comment on column C_F206D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F206D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F206D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F206D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F206D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F206D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F206D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F206D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_F206D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_F206D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_F206D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_F206D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_F206D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_F206D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_F206D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_F206D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
