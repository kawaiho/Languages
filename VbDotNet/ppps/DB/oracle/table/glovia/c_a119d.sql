/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_A119D.       *
 *                                                                     *
 *  Creation Date: 04/08/14  Time: 11:35:20  Oper: SYS  Term: TY000191 *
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
spool ../usersql/c_a119d.log
/*  Drop primary key for table C_A119D  */
alter table GLOVIA.C_A119D
    drop primary key cascade
;
/*  Drop pk index for table C_A119D  */
drop index PK_C_A119D
;
create table GLOVIA.C_A119D
    ( CCN                varchar2(6)     default ' ' not null,
      DIV_NO             varchar2(8)     default ' ' not null,
      DIV_NO_NAME        varchar2(50)    default ' ',
      FREE_ALPHA1_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA2_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA3_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA4_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA5_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA6_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA7_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA8_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA9_TITLE  varchar2(30)    default ' ',
      FREE_ALPHA10_TITLE varchar2(30)    default ' ',
      FREE_NUM1_TITLE    varchar2(30)    default ' ',
      FREE_NUM2_TITLE    varchar2(30)    default ' ',
      FREE_NUM3_TITLE    varchar2(30)    default ' ',
      FREE_NUM4_TITLE    varchar2(30)    default ' ',
      FREE_NUM5_TITLE    varchar2(30)    default ' ',
      FREE_DATE1_TITLE   varchar2(30)    default ' ',
      FREE_DATE2_TITLE   varchar2(30)    default ' ',
      FREE_DATE3_TITLE   varchar2(30)    default ' ',
      SYS_USE_FLG        varchar2(1)     default ' ',
      USER_ALPHA1        varchar2(10)    default ' ',
      USER_ALPHA2        varchar2(20)    default ' ',
      USER_ALPHA3        varchar2(30)    default ' ',
      USER_NUM1          number(11,4)    default 0,
      USER_NUM2          number(13,4)    default 0,
      USER_NUM3          number(15,4)    default 0,
      USER_DATE          date,
      USER_TIME          varchar2(6)     default ' ',
      LOCK_DATE          date,
      LOCK_TIME          varchar2(6)     default ' ',
      INSERT_DTM         varchar2(19)    default ' ',
      INSERT_PROGRAM     varchar2(30)    default ' ',
      INSERT_ID          varchar2(20)    default ' ',
      UPDATE_DTM         varchar2(19)    default ' ',
      UPDATE_PROGRAM     varchar2(30)    default ' ',
      UPDATE_ID          varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_A119D  */
alter table GLOVIA.C_A119D
    add constraint PK_C_A119D primary key
           ( CCN,
             DIV_NO )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_A119D  */
comment on table C_A119D is
'    ‹æ•ªƒ}ƒXƒ^'
;
comment on column C_A119D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_A119D.DIV_NO is
'[Help=     Division No. ]
[Heading=     Division No. ]
[Short=     DIV NO ]
[Paging=     DIV NO ]'
;
comment on column C_A119D.DIV_NO_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA1_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA2_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA3_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA4_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA5_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA6_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA7_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA8_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA9_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_ALPHA10_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_NUM1_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_NUM2_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_NUM3_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_NUM4_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_NUM5_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_DATE1_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_DATE2_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.FREE_DATE3_TITLE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.SYS_USE_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A119D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_A119D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_A119D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_A119D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_A119D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_A119D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_A119D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_A119D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_A119D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_A119D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_A119D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_A119D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_A119D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_A119D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_A119D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_A119D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
