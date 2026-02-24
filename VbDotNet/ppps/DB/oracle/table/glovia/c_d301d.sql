/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D301D.       *
 *                                                                     *
 *  Creation Date: 04/14/14  Time: 16:34:23  Oper: SYS  Term: TY000243 *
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
spool ../usersql/c_d301d.log
/*  Drop primary key for table C_D301D  */
alter table GLOVIA.C_D301D
    drop primary key cascade
;
/*  Drop pk index for table C_D301D  */
drop index PK_C_D301D
;
create table GLOVIA.C_D301D
    ( CCN             varchar2(6)     default ' ' not null,
      IMPORT_MONTH    number(6,0)     default 0,
      DEPO_CD         varchar2(3)     default ' ' not null,
      FILE_CUSTO_CODE varchar2(3)     default ' ' not null,
      FILE_DIV        varchar2(2)     default ' ' not null,
      MAS_LOC         varchar2(3)     default ' ' not null,
      CAR             varchar2(10)    default ' ' not null,
      CUS_ITEM        varchar2(30)    default ' ' not null,
      SHIKIBETSU      varchar2(2)     default ' ' not null,
      EFFBEG_DATE     date                        not null,
      DETAIL_NO       number(5,0)     default 0,
      STOCK_DATE      date                        not null,
      STOCK_DATE_QTY  number(12,0)    default 0,
      BAD_ITEM_QTY    number(12,0)    default 0,
      HOLD_ITEM_QTY   number(12,0)    default 0,
      WAR_LIMIT_QTY   number(12,0)    default 0,
      ERR_LIMIT_QTY   number(12,0)    default 0,
      CREATE_DATE     date,
      PROGRESS_DAYS   number(4,0)     default 0,
      WAR_LIMIT_DAYS  number(4,0)     default 0,
      ERR_LIMIT_DAYS  number(4,0)     default 0,
      PAY_DISP_DIV    varchar2(1)     default ' ',
      DEL_QTY_MULT    number(11,4)    default 0,
      USER_ALPHA1     varchar2(10)    default ' ',
      USER_ALPHA2     varchar2(20)    default ' ',
      USER_ALPHA3     varchar2(30)    default ' ',
      USER_NUM1       number(11,4)    default 0,
      USER_NUM2       number(13,4)    default 0,
      USER_NUM3       number(15,4)    default 0,
      USER_DATE       date,
      USER_TIME       varchar2(6)     default ' ',
      LOCK_DATE       date,
      LOCK_TIME       varchar2(6)     default ' ',
      INSERT_DTM      varchar2(19)    default ' ',
      INSERT_PROGRAM  varchar2(30)    default ' ',
      INSERT_ID       varchar2(20)    default ' ',
      UPDATE_DTM      varchar2(19)    default ' ',
      UPDATE_PROGRAM  varchar2(30)    default ' ',
      UPDATE_ID       varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_D301D  */
alter table GLOVIA.C_D301D
    add constraint PK_C_D301D primary key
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
             STOCK_DATE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D301D  */
comment on table C_D301D is
'    ñæç◊î‘çÜç›å…èÓïÒÉèÅ[ÉN'
;
comment on column C_D301D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D301D.IMPORT_MONTH is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.DEPO_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.FILE_CUSTO_CODE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.FILE_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.MAS_LOC is
'[Help=     ML Identification ]
[Heading=     Mas Loc ]
[Short=     Mas Loc ]
[Paging=     Mas Loc ]'
;
comment on column C_D301D.CAR is
'[Help=     Car Code ]
[Heading=     Car ]
[Short=     Car ]
[Paging=     Car ]'
;
comment on column C_D301D.CUS_ITEM is
'[Help=     Customer"s Item Identification ]
[Heading=     Customer Item ]
[Short=     Cust Item ]
[Paging=     Cust Item ]'
;
comment on column C_D301D.SHIKIBETSU is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_D301D.DETAIL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.STOCK_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.STOCK_DATE_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.BAD_ITEM_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.HOLD_ITEM_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.WAR_LIMIT_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.ERR_LIMIT_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.CREATE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.PROGRESS_DAYS is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.WAR_LIMIT_DAYS is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.ERR_LIMIT_DAYS is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.PAY_DISP_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.DEL_QTY_MULT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D301D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_D301D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_D301D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_D301D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D301D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D301D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D301D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D301D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D301D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_D301D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_D301D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D301D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D301D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D301D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D301D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D301D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
