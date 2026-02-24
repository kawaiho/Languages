/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F103D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:14:52  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_f103d.log
/*  Drop primary key for table C_F103D  */
alter table GLOVIA.C_F103D
    drop primary key cascade
;
create table GLOVIA.C_F103D
    ( CCN            varchar2(6)     default ' ' not null,
      BCR_TYPE       varchar2(3)     default ' ' not null,
      ITEM           varchar2(30)    default ' ' not null,
      REVISION       varchar2(6)     default ' ' not null,
      BCR_ALT        varchar2(2)     default ' ' not null,
      COST_ASOF      date,
      SELF_VA_COST1  number(15,4)    default 0,
      SELF_VA_COST2  number(15,4)    default 0,
      SELF_VA_COST3  number(15,4)    default 0,
      SELF_VA_COST4  number(15,4)    default 0,
      SELF_VA_COST5  number(15,4)    default 0,
      SELF_VA_COST6  number(15,4)    default 0,
      SELF_VA_COST7  number(15,4)    default 0,
      SELF_VA_COST8  number(15,4)    default 0,
      SELF_VA_COST9  number(15,4)    default 0,
      SELF_VA_COST10 number(15,4)    default 0,
      SELF_VA_COST11 number(15,4)    default 0,
      SELF_VA_COST12 number(15,4)    default 0,
      SELF_VA_COST13 number(15,4)    default 0,
      SELF_VA_COST14 number(15,4)    default 0,
      SELF_VA_COST15 number(15,4)    default 0,
      SELF_VA_COST16 number(15,4)    default 0,
      SELF_VA_COST17 number(15,4)    default 0,
      SELF_VA_COST18 number(15,4)    default 0,
      SELF_VA_COST19 number(15,4)    default 0,
      SELF_VA_COST20 number(15,4)    default 0,
      COMP_VA_COST1  number(15,4)    default 0,
      COMP_VA_COST2  number(15,4)    default 0,
      COMP_VA_COST3  number(15,4)    default 0,
      COMP_VA_COST4  number(15,4)    default 0,
      COMP_VA_COST5  number(15,4)    default 0,
      COMP_VA_COST6  number(15,4)    default 0,
      COMP_VA_COST7  number(15,4)    default 0,
      COMP_VA_COST8  number(15,4)    default 0,
      COMP_VA_COST9  number(15,4)    default 0,
      COMP_VA_COST10 number(15,4)    default 0,
      COMP_VA_COST11 number(15,4)    default 0,
      COMP_VA_COST12 number(15,4)    default 0,
      COMP_VA_COST13 number(15,4)    default 0,
      COMP_VA_COST14 number(15,4)    default 0,
      COMP_VA_COST15 number(15,4)    default 0,
      COMP_VA_COST16 number(15,4)    default 0,
      COMP_VA_COST17 number(15,4)    default 0,
      COMP_VA_COST18 number(15,4)    default 0,
      COMP_VA_COST19 number(15,4)    default 0,
      COMP_VA_COST20 number(15,4)    default 0,
      SUM_VA_COST1   number(15,4)    default 0,
      SUM_VA_COST2   number(15,4)    default 0,
      SUM_VA_COST3   number(15,4)    default 0,
      SUM_VA_COST4   number(15,4)    default 0,
      SUM_VA_COST5   number(15,4)    default 0,
      SUM_VA_COST6   number(15,4)    default 0,
      SUM_VA_COST7   number(15,4)    default 0,
      SUM_VA_COST8   number(15,4)    default 0,
      SUM_VA_COST9   number(15,4)    default 0,
      SUM_VA_COST10  number(15,4)    default 0,
      SUM_VA_COST11  number(15,4)    default 0,
      SUM_VA_COST12  number(15,4)    default 0,
      SUM_VA_COST13  number(15,4)    default 0,
      SUM_VA_COST14  number(15,4)    default 0,
      SUM_VA_COST15  number(15,4)    default 0,
      SUM_VA_COST16  number(15,4)    default 0,
      SUM_VA_COST17  number(15,4)    default 0,
      SUM_VA_COST18  number(15,4)    default 0,
      SUM_VA_COST19  number(15,4)    default 0,
      SUM_VA_COST20  number(15,4)    default 0,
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
/*  Create primary key for table C_F103D  */
alter table GLOVIA.C_F103D
    add constraint PK_C_F103D primary key
           ( CCN,
             BCR_TYPE,
             ITEM,
             REVISION,
             BCR_ALT )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_F103D  */
comment on table C_F103D is
'    ïWèÄå¥âøêœè„èÓïÒ'
;
comment on column C_F103D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F103D.BCR_TYPE is
'[Help=     PRV, CUR, ENG, FTR, SIM, STD, FFS (Type may vary by Function) ]
[Heading=     Bcr Type ]
[Short=     Bcr Type ]
[Paging=     Bcr Type ]'
;
comment on column C_F103D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_F103D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_F103D.BCR_ALT is
'[Help=     BOM/Cost/Routing Alternate Identification (Black = Primary) ]
[Heading=     Alternate ]
[Short=     Alt ]
[Paging=     Alt ]'
;
comment on column C_F103D.COST_ASOF is
'[Help=     Item Cost as of Date ]
[Heading=     As of Date ]
[Short=     As of Date ]
[Paging=     Date ]'
;
comment on column C_F103D.SELF_VA_COST1 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST2 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST3 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST4 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST5 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST6 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST7 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST8 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST9 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST10 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST11 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST12 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST13 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST14 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST15 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST16 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST17 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST18 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST19 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.SELF_VA_COST20 is
'[Help=     Self Value Added Cost ]
[Heading=     Self Value Added Cost ]
[Short=     SELF V/A COST ]
[Paging=     SELF V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST1 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST2 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST3 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST4 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST5 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST6 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST7 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST8 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST9 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST10 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST11 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST12 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST13 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST14 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST15 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST16 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST17 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST18 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST19 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.COMP_VA_COST20 is
'[Help=     Composition Value Added Cost ]
[Heading=     Composition Value Added Cost ]
[Short=     COMP V/A COST ]
[Paging=     COMP V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST1 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST2 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST3 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST4 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST5 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST6 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST7 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST8 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST9 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST10 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST11 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST12 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST13 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST14 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST15 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST16 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST17 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST18 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST19 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.SUM_VA_COST20 is
'[Help=     Sum Value Added Cost ]
[Heading=     Sum Value Added Cost ]
[Short=     SUM V/A COST ]
[Paging=     SUM V/A COST ]'
;
comment on column C_F103D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F103D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F103D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F103D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F103D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F103D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F103D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F103D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_F103D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_F103D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_F103D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_F103D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_F103D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_F103D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_F103D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_F103D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
