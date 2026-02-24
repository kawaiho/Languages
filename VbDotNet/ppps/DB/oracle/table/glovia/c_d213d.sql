/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D213D.       *
 *                                                                     *
 *  Creation Date: 04/18/14  Time: 20:05:45  Oper: SYS  Term: TY000407 *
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
spool ../usersql/c_d213d.log
/*  Drop primary key for table C_D213D  */
alter table GLOVIA.C_D213D
    drop primary key cascade
;
/*  Drop pk index for table C_D213D  */
drop index PK_C_D213D
;
create table GLOVIA.C_D213D
    ( CCN                   varchar2(6)     default ' ' not null,
      IMPORT_MONTH          number(6,0)     default 0,
      DEPO_CD               varchar2(3)     default ' ' not null,
      FILE_CUSTO_CODE       varchar2(3)     default ' ' not null,
      FILE_DIV              varchar2(2)     default ' ' not null,
      MAS_LOC               varchar2(3)     default ' ' not null,
      CAR                   varchar2(10)    default ' ' not null,
      CUS_ITEM              varchar2(30)    default ' ' not null,
      SHIKIBETSU            varchar2(2)     default ' ' not null,
      EFFBEG_DATE           date                        not null,
      DETAIL_NO             number(5,0)     default 0,
      DETAIL_SEQ_NO         number(2,0)     default 0,
      DEPO_NAME             varchar2(50)    default ' ',
      FILE_CUSTO_NAME       varchar2(50)    default ' ',
      FILE_DIV_NAME         varchar2(10)    default ' ',
      MLOC_DESC             varchar2(50)    default ' ',
      PAY_CUS_ITEM          varchar2(30)    default ' ',
      TRANS_CUS_ITEM        varchar2(30)    default ' ',
      SHIKIBETSU_NAME       varchar2(50)    default ' ',
      ITEM                  varchar2(30)    default ' ',
      REVISION              varchar2(6)     default ' ',
      DEL_QTY_MULT          number(11,4)    default 0,
      SOURCE_DEPO_CD        varchar2(3)     default ' ',
      SOURCE_DEPO_NAME      varchar2(50)    default ' ',
      TARGET_DEPO_CD        varchar2(3)     default ' ',
      TARGET_DEPO_NAME      varchar2(50)    default ' ',
      PAY_DISP_DIV          varchar2(1)     default ' ',
      REC_CD                varchar2(2)     default ' ',
      CREATE_DATE           date,
      RETURNABLE_NO         number(5,0)     default 0,
      RECV_DATE             date,
      DELV_PLAN_DATE        date,
      DELV_SPECIAL_CD       varchar2(2)     default ' ',
      CS_DELV_LOC           varchar2(10)    default ' ',
      CS_DELV_LOC_SHRT_NAME varchar2(50)    default ' ',
      DELV_PLAN_NUM         varchar2(3)     default ' ',
      FRACT_REC_ISS_DATE    date,
      BAD_ITEM_OCCUR        date,
      BAD_ITEM_QTY          number(2,0)     default 0,
      PAY_TRANS             varchar2(2)     default ' ',
      OTHER_TRANS           varchar2(2)     default ' ',
      RECV_QTY              number(3,0)     default 0,
      ISSUE_QTY             number(3,0)     default 0,
      SCRAP_QTY             number(3,0)     default 0,
      TRANS_QTY             number(3,0)     default 0,
      HOLD_ITEM_QTY         number(3,0)     default 0,
      HOLD_ITEM_DEL_QTY     number(3,0)     default 0,
      LINE_FRACT_QTY        number(3,0)     default 0,
      DETAIL_FRACT_QTY      number(3,0)     default 0,
      DETAIL_NOT_SHIP_FLG   varchar2(1)     default ' ',
      NOTE                  varchar2(100)   default ' ',
      DEPO_FILE_INSERT_NAME varchar2(60)    default ' ',
      DEPO_FILE_NAME        varchar2(60)    default ' ',
      DEPO_SHEET_NAME       varchar2(60)    default ' ',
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
/*  Create primary key for table C_D213D  */
alter table GLOVIA.C_D213D
    add constraint PK_C_D213D primary key
           ( CCN,
             IMPORT_MONTH,
             DEPO_CD,
             FILE_CUSTO_CODE,
             FILE_DIV,
             MAS_LOC,
             CAR,
             CUS_ITEM,
             SHIKIBETSU,
             EFFBEG_DATE,
             DETAIL_NO,
             DETAIL_SEQ_NO )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D213D  */
comment on table C_D213D is
'    ä«óùë‰í†éÊçûÉfÅ[É^'
;
comment on column C_D213D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D213D.IMPORT_MONTH is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DEPO_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.FILE_CUSTO_CODE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.FILE_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_D213D.CAR is
'[Help=     Car Code ]
[Heading=     Car ]
[Short=     Car ]
[Paging=     Car ]'
;
comment on column C_D213D.CUS_ITEM is
'[Help=     Customer"s Item Identification ]
[Heading=     Customer Item ]
[Short=     Cust Item ]
[Paging=     Cust Item ]'
;
comment on column C_D213D.SHIKIBETSU is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_D213D.DETAIL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DETAIL_SEQ_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DEPO_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.FILE_CUSTO_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.FILE_DIV_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.MLOC_DESC is
'[Help=     ML Description ]
[Heading=     Description ]
[Short=     Description ]
[Paging=     Description ]'
;
comment on column C_D213D.PAY_CUS_ITEM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.TRANS_CUS_ITEM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.SHIKIBETSU_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_D213D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_D213D.DEL_QTY_MULT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.SOURCE_DEPO_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.SOURCE_DEPO_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.TARGET_DEPO_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.TARGET_DEPO_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.PAY_DISP_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.REC_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.CREATE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.RETURNABLE_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.RECV_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DELV_PLAN_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DELV_SPECIAL_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.CS_DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.CS_DELV_LOC_SHRT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DELV_PLAN_NUM is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.FRACT_REC_ISS_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.BAD_ITEM_OCCUR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.BAD_ITEM_QTY is
'[Help=     PAY_TRANS ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.PAY_TRANS is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.OTHER_TRANS is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.RECV_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.ISSUE_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.SCRAP_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.TRANS_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.HOLD_ITEM_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.HOLD_ITEM_DEL_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.LINE_FRACT_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DETAIL_FRACT_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DETAIL_NOT_SHIP_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.NOTE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DEPO_FILE_INSERT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DEPO_FILE_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.DEPO_SHEET_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D213D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_D213D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_D213D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_D213D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D213D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D213D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D213D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D213D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D213D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_D213D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_D213D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D213D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D213D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D213D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D213D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D213D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
