CREATE OR REPLACE
  VIEW C_F101V (
       CCN,
       COST_DESC1,
       COST_DESC2,
       COST_DESC3,
       COST_DESC4,
       COST_DESC5,
       COST_DESC6,
       COST_DESC7,
       COST_DESC8,
       COST_DESC9,
       COST_DESC10,
       COST_DESC11,
       COST_DESC12,
       COST_DESC13,
       COST_DESC14,
       COST_DESC15,
       COST_DESC16,
       COST_DESC17,
       COST_DESC18,
       COST_DESC19,
       COST_DESC20)
    AS
SELECT C.CCN,
       NVL((
          SELECT A1.DIV_DTL_NO_NAME
           FROM C_A120D A1
           WHERE A1.CCN = C.CCN
             AND A1.DIV_NO = 'F09001'
             AND A1.DIV_DTL_NO = '01'
       ), '未使用'),
       NVL((
          SELECT A2.DIV_DTL_NO_NAME
           FROM C_A120D A2
           WHERE A2.CCN = C.CCN
             AND A2.DIV_NO = 'F09001'
             AND A2.DIV_DTL_NO = '02'
       ), '未使用'),
       NVL((
          SELECT A3.DIV_DTL_NO_NAME
           FROM C_A120D A3
           WHERE A3.CCN = C.CCN
             AND A3.DIV_NO = 'F09001'
             AND A3.DIV_DTL_NO = '03'
       ), '未使用'),
       NVL((
          SELECT A4.DIV_DTL_NO_NAME
           FROM C_A120D A4
           WHERE A4.CCN = C.CCN
             AND A4.DIV_NO = 'F09001'
             AND A4.DIV_DTL_NO = '04'
       ), '未使用'),
       NVL((
          SELECT A5.DIV_DTL_NO_NAME
           FROM C_A120D A5
           WHERE A5.CCN = C.CCN
             AND A5.DIV_NO = 'F09001'
             AND A5.DIV_DTL_NO = '05'
       ), '未使用'),
       NVL((
          SELECT A6.DIV_DTL_NO_NAME
           FROM C_A120D A6
           WHERE A6.CCN = C.CCN
             AND A6.DIV_NO = 'F09001'
             AND A6.DIV_DTL_NO = '06'
       ), '未使用'),
       NVL((
          SELECT A7.DIV_DTL_NO_NAME
           FROM C_A120D A7
           WHERE A7.CCN = C.CCN
             AND A7.DIV_NO = 'F09001'
             AND A7.DIV_DTL_NO = '07'
       ), '未使用'),
       NVL((
          SELECT A8.DIV_DTL_NO_NAME
           FROM C_A120D A8
           WHERE A8.CCN = C.CCN
             AND A8.DIV_NO = 'F09001'
             AND A8.DIV_DTL_NO = '08'
       ), '未使用'),
       NVL((
          SELECT A9.DIV_DTL_NO_NAME
           FROM C_A120D A9
           WHERE A9.CCN = C.CCN
             AND A9.DIV_NO = 'F09001'
             AND A9.DIV_DTL_NO = '09'
       ), '未使用'),
       NVL((
          SELECT A10.DIV_DTL_NO_NAME
           FROM C_A120D A10
           WHERE A10.CCN = C.CCN
             AND A10.DIV_NO = 'F09001'
             AND A10.DIV_DTL_NO = '10'
       ), '未使用'),
       NVL((
          SELECT A11.DIV_DTL_NO_NAME
           FROM C_A120D A11
           WHERE A11.CCN = C.CCN
             AND A11.DIV_NO = 'F09001'
             AND A11.DIV_DTL_NO = '11'
       ), '未使用'),
       NVL((
          SELECT A12.DIV_DTL_NO_NAME
           FROM C_A120D A12
           WHERE A12.CCN = C.CCN
             AND A12.DIV_NO = 'F09001'
             AND A12.DIV_DTL_NO = '12'
       ), '未使用'),
       NVL((
          SELECT A13.DIV_DTL_NO_NAME
           FROM C_A120D A13
           WHERE A13.CCN = C.CCN
             AND A13.DIV_NO = 'F09001'
             AND A13.DIV_DTL_NO = '13'
       ), '未使用'),
       NVL((
          SELECT A14.DIV_DTL_NO_NAME
           FROM C_A120D A14
           WHERE A14.CCN = C.CCN
             AND A14.DIV_NO = 'F09001'
             AND A14.DIV_DTL_NO = '14'
       ), '未使用'),
       NVL((
          SELECT A15.DIV_DTL_NO_NAME
           FROM C_A120D A15
           WHERE A15.CCN = C.CCN
             AND A15.DIV_NO = 'F09001'
             AND A15.DIV_DTL_NO = '15'
       ), '未使用'),
       NVL((
          SELECT A16.DIV_DTL_NO_NAME
           FROM C_A120D A16
           WHERE A16.CCN = C.CCN
             AND A16.DIV_NO = 'F09001'
             AND A16.DIV_DTL_NO = '16'
       ), '未使用'),
       NVL((
          SELECT A17.DIV_DTL_NO_NAME
           FROM C_A120D A17
           WHERE A17.CCN = C.CCN
             AND A17.DIV_NO = 'F09001'
             AND A17.DIV_DTL_NO = '17'
       ), '未使用'),
       NVL((
          SELECT A18.DIV_DTL_NO_NAME
           FROM C_A120D A18
           WHERE A18.CCN = C.CCN
             AND A18.DIV_NO = 'F09001'
             AND A18.DIV_DTL_NO = '18'
       ), '未使用'),
       NVL((
          SELECT A19.DIV_DTL_NO_NAME
           FROM C_A120D A19
           WHERE A19.CCN = C.CCN
             AND A19.DIV_NO = 'F09001'
             AND A19.DIV_DTL_NO = '19'
       ), '未使用'),
       NVL((
          SELECT A20.DIV_DTL_NO_NAME
           FROM C_A120D A20
           WHERE A20.CCN = C.CCN
             AND A20.DIV_NO = 'F09001'
             AND A20.DIV_DTL_NO = '20'
       ), '未使用')
  FROM CCN C
 WHERE EXISTS (
         SELECT *
           FROM C_A120D A
          WHERE A.CCN = C.CCN
            AND A.DIV_NO = 'F09001'
       )
/
