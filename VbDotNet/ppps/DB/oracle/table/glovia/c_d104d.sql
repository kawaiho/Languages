/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D104D.       *
 *                                                                     *
 *  Creation Date: 04/17/14  Time: 12:17:20  Oper: SYS  Term: TY000293 *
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
spool ../usersql/c_d104d.log
/*  Drop primary key for table C_D104D  */
alter table GLOVIA.C_D104D
    drop primary key cascade
;
/*  Drop pk index for table C_D104D  */
drop index PK_C_D104D
;
create table GLOVIA.C_D104D
    ( CCN                 varchar2(6)     default ' ' not null,
      CUSTOMER            varchar2(10)    default ' ' not null,
      CUS_BUY_LOC         varchar2(6)     default ' ' not null,
      CUS_SHIP_LOC        varchar2(6)     default ' ' not null,
      CUS_ITEM            varchar2(30)    default ' ' not null,
      CUS_REV             varchar2(6)     default ' ' not null,
      CS_CUSTOMER         varchar2(8)     default ' ' not null,
      CS_FACTORY          varchar2(2)     default ' ' not null,
      CS_DELV_LOC         varchar2(10)    default ' ' not null,
      EFFBEG_DATE         date                        not null,
      CAR                 varchar2(10)    default ' ',
      SHIKIBETSU          varchar2(2)     default ' ',
      HV_LIST_GRP         varchar2(2)     default ' ',
      HV_LIST_GRP_REP_FLG varchar2(1)     default ' ',
      ITEM                varchar2(30)    default ' ',
      REVISION            varchar2(6)     default ' ',
      PROD_IND_DIV        varchar2(2)     default ' ',
      DEL_QTY_MULT        number(11,4)    default 0,
      BIND_QTY            number(4,0)     default 0,
      FINAL_DELIVERY_DATE date,
      PLANNER_ID          varchar2(20)    default ' ',
      NOTE                varchar2(100)   default ' ',
      TEMP_ENTRY_FLG      varchar2(1)     default ' ',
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
/*  Create primary key for table C_D104D  */
alter table GLOVIA.C_D104D
    add constraint PK_C_D104D primary key
           ( CCN,
             CUSTOMER,
             CUS_BUY_LOC,
             CUS_SHIP_LOC,
             CUS_ITEM,
             CUS_REV,
             CS_CUSTOMER,
             CS_FACTORY,
             CS_DELV_LOC,
             EFFBEG_DATE )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D104D  */
comment on table C_D104D is
'    ãqêÊïiî‘Å^é‘éÌïRïtÉ}ÉXÉ^'
;
comment on column C_D104D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D104D.CUSTOMER is
'[Help=     Customer Identification ]
[Heading=     Customer ]
[Short=     Cust ]
[Paging=     Cust ]'
;
comment on column C_D104D.CUS_BUY_LOC is
'[Help=     Customer Buying Location ]
[Heading=     Buying Loc ]
[Short=     Buy Loc ]
[Paging=     Buy Loc ]'
;
comment on column C_D104D.CUS_SHIP_LOC is
'[Help=     Customer Ship-To Location ]
[Heading=     Ship-To Location ]
[Short=     Ship Loc ]
[Paging=     Ship Loc ]'
;
comment on column C_D104D.CUS_ITEM is
'[Help=     Customer"s Item Identification ]
[Heading=     Customer Item ]
[Short=     Cust Item ]
[Paging=     Cust Item ]'
;
comment on column C_D104D.CUS_REV is
'[Help=     Customer"s Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_D104D.CS_CUSTOMER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.CS_FACTORY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.CS_DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_D104D.CAR is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.SHIKIBETSU is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.HV_LIST_GRP is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.HV_LIST_GRP_REP_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_D104D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_D104D.PROD_IND_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.DEL_QTY_MULT is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.BIND_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.FINAL_DELIVERY_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.PLANNER_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.NOTE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.TEMP_ENTRY_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.USER_ALPHA1 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.USER_ALPHA2 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.USER_ALPHA3 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D104D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D104D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D104D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D104D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D104D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D104D.LOCK_DATE is
'[Help=     Lock Date ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_D104D.LOCK_TIME is
'[Help=     Lock Time ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_D104D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D104D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D104D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D104D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D104D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D104D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
