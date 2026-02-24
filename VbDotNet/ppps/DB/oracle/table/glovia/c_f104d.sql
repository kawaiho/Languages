/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_F104D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 10:15:01  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_f104d.log
/*  Drop primary key for table C_F104D  */
alter table GLOVIA.C_F104D
    drop primary key cascade
;
create table GLOVIA.C_F104D
    ( CCN                  varchar2(6)     default ' ' not null,
      BCR_TYPE             varchar2(3)     default ' ' not null,
      ITEM                 varchar2(30)    default ' ' not null,
      REVISION             varchar2(6)     default ' ' not null,
      BCR_ALT              varchar2(2)     default ' ' not null,
      COST_ASOF            date,
      MKT_SLF_VA_CST_DTL1  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL2  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL3  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL4  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL5  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL6  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL7  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL8  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL9  number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL10 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL11 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL12 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL13 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL14 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL15 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL16 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL17 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL18 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL19 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL20 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL21 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL22 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL23 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL24 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL25 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL26 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL27 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL28 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL29 number(15,4)    default 0,
      MKT_SLF_VA_CST_DTL30 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL1  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL2  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL3  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL4  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL5  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL6  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL7  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL8  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL9  number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL10 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL11 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL12 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL13 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL14 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL15 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL16 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL17 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL18 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL19 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL20 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL21 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL22 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL23 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL24 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL25 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL26 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL27 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL28 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL29 number(15,4)    default 0,
      MKT_CMP_VA_CST_DTL30 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL1  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL2  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL3  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL4  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL5  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL6  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL7  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL8  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL9  number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL10 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL11 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL12 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL13 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL14 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL15 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL16 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL17 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL18 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL19 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL20 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL21 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL22 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL23 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL24 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL25 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL26 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL27 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL28 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL29 number(15,4)    default 0,
      MKT_SUM_VA_CST_DTL30 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL1  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL2  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL3  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL4  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL5  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL6  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL7  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL8  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL9  number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL10 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL11 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL12 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL13 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL14 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL15 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL16 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL17 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL18 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL19 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL20 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL21 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL22 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL23 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL24 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL25 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL26 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL27 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL28 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL29 number(15,4)    default 0,
      DSC_SLF_VA_CST_DTL30 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL1  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL2  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL3  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL4  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL5  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL6  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL7  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL8  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL9  number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL10 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL11 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL12 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL13 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL14 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL15 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL16 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL17 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL18 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL19 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL20 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL21 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL22 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL23 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL24 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL25 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL26 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL27 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL28 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL29 number(15,4)    default 0,
      DSC_CMP_VA_CST_DTL30 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL1  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL2  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL3  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL4  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL5  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL6  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL7  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL8  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL9  number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL10 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL11 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL12 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL13 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL14 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL15 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL16 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL17 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL18 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL19 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL20 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL21 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL22 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL23 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL24 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL25 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL26 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL27 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL28 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL29 number(15,4)    default 0,
      DSC_SUM_VA_CST_DTL30 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL1  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL2  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL3  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL4  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL5  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL6  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL7  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL8  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL9  number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL10 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL11 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL12 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL13 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL14 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL15 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL16 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL17 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL18 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL19 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL20 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL21 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL22 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL23 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL24 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL25 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL26 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL27 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL28 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL29 number(15,4)    default 0,
      SUM_SLF_VA_CST_DTL30 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL1  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL2  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL3  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL4  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL5  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL6  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL7  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL8  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL9  number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL10 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL11 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL12 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL13 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL14 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL15 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL16 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL17 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL18 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL19 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL20 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL21 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL22 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL23 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL24 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL25 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL26 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL27 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL28 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL29 number(15,4)    default 0,
      SUM_CMP_VA_CST_DTL30 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL1  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL2  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL3  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL4  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL5  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL6  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL7  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL8  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL9  number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL10 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL11 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL12 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL13 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL14 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL15 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL16 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL17 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL18 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL19 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL20 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL21 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL22 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL23 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL24 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL25 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL26 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL27 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL28 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL29 number(15,4)    default 0,
      SUM_SUM_VA_CST_DTL30 number(15,4)    default 0,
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
/*  Create primary key for table C_F104D  */
alter table GLOVIA.C_F104D
    add constraint PK_C_F104D primary key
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
/*  Create table and column comments for table C_F104D  */
comment on table C_F104D is
'    ïWèÄå¥âøêœè„èÓïÒÅiì‡ñÛÅj'
;
comment on column C_F104D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_F104D.BCR_TYPE is
'[Help=     PRV, CUR, ENG, FTR, SIM, STD, FFS (Type may vary by Function) ]
[Heading=     Bcr Type ]
[Short=     Bcr Type ]
[Paging=     Bcr Type ]'
;
comment on column C_F104D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_F104D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_F104D.BCR_ALT is
'[Help=     BOM/Cost/Routing Alternate Identification (Black = Primary) ]
[Heading=     Alternate ]
[Short=     Alt ]
[Paging=     Alt ]'
;
comment on column C_F104D.COST_ASOF is
'[Help=     Item Cost as of Date ]
[Heading=     As of Date ]
[Short=     As of Date ]
[Paging=     Date ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL1 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL2 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL3 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL4 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL5 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL6 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL7 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL8 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL9 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL10 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL11 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL12 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL13 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL14 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL15 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL16 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL17 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL18 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL19 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL20 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL21 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL22 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL23 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL24 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL25 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL26 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL27 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL28 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL29 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_SLF_VA_CST_DTL30 is
'[Help=     Market Self Value Added Cost Detail ]
[Heading=     Market Self V/A Cost Detail ]
[Short=     MKT SELF V/A CST DET ]
[Paging=     MKT SELF V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL1 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL2 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL3 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL4 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL5 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL6 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL7 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL8 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL9 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL10 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL11 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL12 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL13 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL14 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL15 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL16 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL17 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL18 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL19 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL20 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL21 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL22 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL23 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL24 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL25 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL26 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL27 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL28 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL29 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_CMP_VA_CST_DTL30 is
'[Help=     Market Composition Value Added Cost Detail ]
[Heading=     Market Comp V/A Cost Detail ]
[Short=     MKT COMP V/A CST DET ]
[Paging=     MKT COMP V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL1 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL2 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL3 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL4 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL5 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL6 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL7 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL8 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL9 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL10 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL11 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL12 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL13 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL14 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL15 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL16 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL17 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL18 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL19 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL20 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL21 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL22 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL23 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL24 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL25 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL26 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL27 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL28 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL29 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.MKT_SUM_VA_CST_DTL30 is
'[Help=     Market Sum Value Added Cost Detail ]
[Heading=     Market Sum V/A Cost Detail ]
[Short=     MKT SUM V/A CST DET ]
[Paging=     MKT SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL1 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL2 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL3 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL4 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL5 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL6 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL7 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL8 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL9 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL10 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL11 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL12 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL13 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL14 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL15 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL16 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL17 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL18 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL19 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL20 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL21 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL22 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL23 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL24 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL25 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL26 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL27 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL28 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL29 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_SLF_VA_CST_DTL30 is
'[Help=     Discountable Self Value Added Cost Detail ]
[Heading=     Disc-able Self V/A Cost Detail ]
[Short=     DSC SLF V/A CST DET ]
[Paging=     DSC SLF V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL1 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL2 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL3 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL4 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL5 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL6 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL7 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL8 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL9 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL10 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL11 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL12 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL13 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL14 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL15 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL16 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL17 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL18 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL19 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL20 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL21 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL22 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL23 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL24 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL25 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL26 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL27 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL28 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL29 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_CMP_VA_CST_DTL30 is
'[Help=     Discountable Composition Value Added Cost Detail ]
[Heading=     Disc-able Comp V/A Cost Detail ]
[Short=     DSC CMP V/A CST DET ]
[Paging=     DSC CMP V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL1 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL2 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL3 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL4 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL5 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL6 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL7 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL8 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL9 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL10 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL11 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL12 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL13 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL14 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL15 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL16 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL17 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL18 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL19 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL20 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL21 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL22 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL23 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL24 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL25 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL26 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL27 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL28 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL29 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.DSC_SUM_VA_CST_DTL30 is
'[Help=     Discountable Sum Value Added Cost Detail ]
[Heading=     Disc-able Sum V/A Cost Detail ]
[Short=     DSC SUM V/A CST DET ]
[Paging=     DSC SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL1 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL2 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL3 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL4 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL5 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL6 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL7 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL8 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL9 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL10 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL11 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL12 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL13 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL14 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL15 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL16 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL17 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL18 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL19 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL20 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL21 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL22 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL23 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL24 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL25 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL26 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL27 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL28 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL29 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_SLF_VA_CST_DTL30 is
'[Help=     Sum Self Value Added Cost Detail ]
[Heading=     Sum Self V/A Cost Detail ]
[Short=     SUM SELF V/A CST DET ]
[Paging=     SUM SELF V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL1 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL2 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL3 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL4 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL5 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL6 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL7 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL8 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL9 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL10 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL11 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL12 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL13 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL14 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL15 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL16 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL17 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL18 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL19 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL20 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL21 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL22 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL23 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL24 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL25 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL26 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL27 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL28 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL29 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_CMP_VA_CST_DTL30 is
'[Help=     Sum Composition Value Added Cost Detail ]
[Heading=     Sum Comp V/A Cost Detail ]
[Short=     SUM COMP V/A CST DET ]
[Paging=     SUM COMP V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL1 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL2 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL3 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL4 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL5 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL6 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL7 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL8 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL9 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL10 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL11 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL12 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL13 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL14 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL15 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL16 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL17 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL18 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL19 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL20 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL21 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL22 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL23 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL24 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL25 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL26 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL27 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL28 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL29 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.SUM_SUM_VA_CST_DTL30 is
'[Help=     Sum Sum Value Added Cost Detail ]
[Heading=     Sum Sum V/A Cost Detail ]
[Short=     SUM SUM V/A CST DET ]
[Paging=     SUM SUM V/A CST DET ]'
;
comment on column C_F104D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_F104D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_F104D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_F104D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_F104D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_F104D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_F104D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_F104D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_F104D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_F104D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_F104D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_F104D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_F104D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_F104D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_F104D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_F104D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
