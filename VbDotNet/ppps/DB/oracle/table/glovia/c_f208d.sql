/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F208D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:18:08  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_f208d.log
/*  Drop primary key for table C_F208D  */
alter table GLOVIA.C_F208D
    drop primary key cascade
;
create table GLOVIA.C_F208D
    ( CCN            varchar2(6)     default ' ' not null,
      ZONE_CD        varchar2(4)     default ' ' not null,
      BUDGET_GROUP   varchar2(8)     default ' ' not null,
      YEAR_MONTH     varchar2(6)     default ' ' not null,
      VA_COST1       number(15,4)    default 0,
      VA_COST2       number(15,4)    default 0,
      VA_COST3       number(15,4)    default 0,
      VA_COST4       number(15,4)    default 0,
      VA_COST5       number(15,4)    default 0,
      VA_COST6       number(15,4)    default 0,
      VA_COST7       number(15,4)    default 0,
      VA_COST8       number(15,4)    default 0,
      VA_COST9       number(15,4)    default 0,
      VA_COST10      number(15,4)    default 0,
      VA_COST11      number(15,4)    default 0,
      VA_COST12      number(15,4)    default 0,
      VA_COST13      number(15,4)    default 0,
      VA_COST14      number(15,4)    default 0,
      VA_COST15      number(15,4)    default 0,
      VA_COST16      number(15,4)    default 0,
      VA_COST17      number(15,4)    default 0,
      VA_COST18      number(15,4)    default 0,
      VA_COST19      number(15,4)    default 0,
      VA_COST20      number(15,4)    default 0,
      USER_ALPHA1    varchar2(10)    default ' ',
      USER_ALPHA2    varchar2(20)    default ' ',
      USER_ALPHA3    varchar2(30)    default ' ',
      USER_NUM1      number(11,4)    default 0,
      USER_NUM2      number(13,4)    default 0,
      USER_NUM3      number(15,4)    default 0,
      USER_DATE      date,
      USER_TIME      varchar2(6)     default ' ',
      LOCK_DATE      date,
      LOCK_TIME      varchar2(6)     default ' ',
      INSERT_DTM     varchar2(19)    default ' ',
      INSERT_PROGRAM varchar2(30)    default ' ',
      INSERT_ID      varchar2(20)    default ' ',
      UPDATE_DTM     varchar2(19)    default ' ',
      UPDATE_PROGRAM varchar2(30)    default ' ',
      UPDATE_ID      varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_F208D  */
alter table GLOVIA.C_F208D
    add constraint PK_C_F208D primary key
           ( CCN,
             ZONE_CD,
             BUDGET_GROUP,
             YEAR_MONTH )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_F208D  */
comment on table C_F208D is
'    É]Å[Éì/çHíˆé¿ê—ïtâ¡âøílíPâø'
;
comment on column C_F208D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F208D.ZONE_CD is
'[Help=     Zone Code ]
[Heading=     Zone Code ]
[Short=     ZONE CD ]
[Paging=     ZONE CD ]'
;
comment on column C_F208D.BUDGET_GROUP is
'[Help=     Budget Group ]
[Heading=     Budget group ]
[Short=     Bdgt Grp ]
[Paging=     Bdgt Grp ]'
;
comment on column C_F208D.YEAR_MONTH is
'[Help=     Year Month ]
[Heading=     Year Month ]
[Short=     YR MO ]
[Paging=     YR MO ]'
;
comment on column C_F208D.VA_COST1 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST2 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST3 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST4 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST5 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST6 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST7 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST8 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST9 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST10 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST11 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST12 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST13 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST14 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST15 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST16 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST17 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST18 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST19 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.VA_COST20 is
'[Help=     Value Added Cost ]
[Heading=     Value Added Cost ]
[Short=     Value Added ]
[Paging=     Value Added ]'
;
comment on column C_F208D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F208D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F208D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F208D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F208D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F208D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F208D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F208D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_F208D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_F208D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_F208D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_F208D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_F208D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_F208D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_F208D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_F208D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
