/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_D206D.       *
 *                                                                     *
 *  Creation Date: 04/18/14  Time: 20:03:44  Oper: SYS  Term: TY000407 *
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
spool ../usersql/c_d206d.log
/*  Drop primary key for table C_D206D  */
alter table GLOVIA.C_D206D
    drop primary key cascade
;
/*  Drop pk index for table C_D206D  */
drop index PK_C_D206D
;
create table GLOVIA.C_D206D
    ( CCN                 varchar2(6)     default ' ' not null,
      BUSINESS_DIV        varchar2(2)     default ' ' not null,
      PRIVATE_DIV         varchar2(2)     default ' ' not null,
      BASE_DATE           number(6,0)     default 0,
      DELV_INSERT_NAME    varchar2(60)    default ' ' not null,
      PRIVATE_DATE        number(6,0)     default 0,
      DETAIL_NO           number(3,0)     default 0,
      BUSINESS_DIV_NOTE   varchar2(20)    default ' ',
      CUSTOMER            varchar2(10)    default ' ',
      CUS_BUY_LOC         varchar2(6)     default ' ',
      CUS_SHIP_LOC        varchar2(6)     default ' ',
      CUS_ITEM            varchar2(30)    default ' ',
      CUS_REV             varchar2(6)     default ' ',
      CS_CUSTOMER         varchar2(8)     default ' ',
      CS_FACTORY          varchar2(2)     default ' ',
      CS_DELV_LOC         varchar2(10)    default ' ',
      EFFBEG_DATE         date,
      MONTH_QTY           number(15,4)    default 0,
      RP_QTY01            number(15,4)    default 0,
      RP_QTY02            number(15,4)    default 0,
      RP_QTY03            number(15,4)    default 0,
      RP_QTY04            number(15,4)    default 0,
      RP_QTY05            number(15,4)    default 0,
      RP_QTY06            number(15,4)    default 0,
      RP_QTY07            number(15,4)    default 0,
      RP_QTY08            number(15,4)    default 0,
      RP_QTY09            number(15,4)    default 0,
      RP_QTY10            number(15,4)    default 0,
      RP_QTY11            number(15,4)    default 0,
      RP_QTY12            number(15,4)    default 0,
      RP_QTY13            number(15,4)    default 0,
      RP_QTY14            number(15,4)    default 0,
      RP_QTY15            number(15,4)    default 0,
      RP_QTY16            number(15,4)    default 0,
      RP_QTY17            number(15,4)    default 0,
      RP_QTY18            number(15,4)    default 0,
      RP_QTY19            number(15,4)    default 0,
      RP_QTY20            number(15,4)    default 0,
      RP_QTY21            number(15,4)    default 0,
      RP_QTY22            number(15,4)    default 0,
      RP_QTY23            number(15,4)    default 0,
      RP_QTY24            number(15,4)    default 0,
      RP_QTY25            number(15,4)    default 0,
      RP_QTY26            number(15,4)    default 0,
      RP_QTY27            number(15,4)    default 0,
      RP_QTY28            number(15,4)    default 0,
      RP_QTY29            number(15,4)    default 0,
      RP_QTY30            number(15,4)    default 0,
      RP_QTY31            number(15,4)    default 0,
      PRIVATE_INSERT_NAME varchar2(60)    default ' ',
      PRIVATE_FILE_NAME   varchar2(60)    default ' ',
      DISUSE_FLG          varchar2(1)     default ' ',
      OUT_DATE            date,
      OUT_TIME            varchar2(6)     default ' ',
      OUT_ID              varchar2(20)    default ' ',
      OUT_BOOK            varchar2(60)    default ' ',
      OUT_SHEET           varchar2(60)    default ' ',
      OUT_ROW             number(4,0)     default 0,
      MESSAGE_ID          varchar2(5)     default ' ',
      NOTE                varchar2(100)   default ' ',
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
/*  Create primary key for table C_D206D  */
alter table GLOVIA.C_D206D
    add constraint PK_C_D206D primary key
           ( CCN,
             BUSINESS_DIV,
             PRIVATE_DIV,
             BASE_DATE,
             DELV_INSERT_NAME,
             PRIVATE_DATE,
             DETAIL_NO )
             using index
             initrans   2
             maxtrans   255
             tablespace DATA01
             pctfree    10
;
/*  Create table and column comments for table C_D206D  */
comment on table C_D206D is
'    î[ì¸åvâÊñæç◊'
;
comment on column C_D206D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_D206D.BUSINESS_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.PRIVATE_DIV is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.BASE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.DELV_INSERT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.PRIVATE_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.DETAIL_NO is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.BUSINESS_DIV_NOTE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.CUSTOMER is
'[Help=     Customer Identification ]
[Heading=     Customer ]
[Short=     Cust ]
[Paging=     Cust ]'
;
comment on column C_D206D.CUS_BUY_LOC is
'[Help=     Customer Buying Location ]
[Heading=     Buying Loc ]
[Short=     Buy Loc ]
[Paging=     Buy Loc ]'
;
comment on column C_D206D.CUS_SHIP_LOC is
'[Help=     Customer Ship-To Location ]
[Heading=     Ship-To Location ]
[Short=     Ship Loc ]
[Paging=     Ship Loc ]'
;
comment on column C_D206D.CUS_ITEM is
'[Help=     Customer"s Item Identification ]
[Heading=     Customer Item ]
[Short=     Cust Item ]
[Paging=     Cust Item ]'
;
comment on column C_D206D.CUS_REV is
'[Help=     Customer"s Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_D206D.CS_CUSTOMER is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.CS_FACTORY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.CS_DELV_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_D206D.MONTH_QTY is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY01 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY02 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY03 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY04 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY05 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY06 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY07 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY08 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY09 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY10 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY11 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY12 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY13 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY14 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY15 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY16 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY17 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY18 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY19 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY20 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY21 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY22 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY23 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY24 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY25 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY26 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY27 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY28 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY29 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY30 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.RP_QTY31 is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.PRIVATE_INSERT_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.PRIVATE_FILE_NAME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.DISUSE_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_BOOK is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_SHEET is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.OUT_ROW is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.MESSAGE_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.NOTE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_D206D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_D206D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_D206D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_D206D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_D206D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_D206D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_D206D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_D206D.LOCK_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.LOCK_TIME is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_D206D.INSERT_DTM is
'[Help=     Insert Dtm ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_D206D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_D206D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_D206D.UPDATE_DTM is
'[Help=     Update Dtm ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_D206D.UPDATE_PROGRAM is
'[Help=     Update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_D206D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
