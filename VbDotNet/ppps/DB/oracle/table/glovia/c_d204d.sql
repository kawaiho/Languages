/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D204D.       *
 *                                                                     *
 *  Creation Date: 04/18/14  Time: 20:02:15  Oper: SYS  Term: TY000407 *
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
spool ../usersql/c_d204d.log
/*  Drop primary key for table C_D204D  */
alter table GLOVIA.C_D204D
    drop primary key cascade
;
/*  Drop pk index for table C_D204D  */
drop index PK_C_D204D
;
create table GLOVIA.C_D204D
    ( CCN                 varchar2(6)     default ' ' not null,
      BUSINESS_DIV        varchar2(2)     default ' ' not null,
      PRIVATE_DIV         varchar2(2)     default ' ' not null,
      BASE_DATE           number(6,0)     default 0,
      PRIVATE_INSERT_NAME varchar2(60)    default ' ' not null,
      PRIVATE_DATE        number(6,0)     default 0,
      DETAIL_NO           number(3,0)     default 0,
      HV_CAR              number(3,0)     default 0,
      HV_CAR_NAME         varchar2(50)    default ' ',
      EXP_DIV             varchar2(1)     default ' ',
      EXP_DIV_NAME        varchar2(10)    default ' ',
      MONTH_QTY           number(15,4)    default 0,
      MESSAGE_ID          varchar2(5)     default ' ',
      USER_ALPHA1         varchar2(10)    default ' ',
      USER_ALPHA2         varchar2(20)    default ' ',
      USER_ALPHA3         varchar2(30)    default ' ',
      USER_NUM1           number(11,4)    default 0,
      USER_NUM2           number(13,4)    default 0,
      USER_NUM3           number(15,4)    default 0,
      USER_DATE           date,
      USER_TIME           varchar2(6)     default ' ',
      LOCK_DATE           date,
      LOCK_TIME           varchar2(6)     default ' ',
      INSERT_DTM          varchar2(19)    default ' ',
      INSERT_PROGRAM      varchar2(30)    default ' ',
      INSERT_ID           varchar2(20)    default ' ',
      UPDATE_DTM          varchar2(19)    default ' ',
      UPDATE_PROGRAM      varchar2(30)    default ' ',
      UPDATE_ID           varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_D204D  */
alter table GLOVIA.C_D204D
    add constraint PK_C_D204D primary key
           ( CCN,
             BUSINESS_DIV,
             PRIVATE_DIV,
             BASE_DATE,
             PRIVATE_INSERT_NAME,
             PRIVATE_DATE,
             DETAIL_NO )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D204D  */
comment on table C_D204D is
'    HVë‰êîàÍóóñæç◊'
;
comment on column C_D204D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D204D.BUSINESS_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.PRIVATE_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.BASE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.PRIVATE_INSERT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.PRIVATE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.DETAIL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.HV_CAR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.HV_CAR_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.EXP_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.EXP_DIV_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.MONTH_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.MESSAGE_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D204D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_D204D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_D204D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_D204D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D204D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D204D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D204D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D204D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D204D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_D204D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_D204D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D204D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D204D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D204D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D204D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D204D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
