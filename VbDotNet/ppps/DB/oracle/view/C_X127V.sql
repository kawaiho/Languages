CREATE OR REPLACE VIEW GLOVIA.C_X127V
	(CCN, BUDGET_GROUP, STOCK_YM, ITEM, REVISION, QTY) 
AS 
SELECT DISTINCT
  CCN
 ,BUDGET_GROUP
 ,TO_CHAR(SYSDATE, 'YYYYMM') AS STOCK_YM
 ,ITEM
 ,REVISION
 ,QTY
FROM
 (SELECT
    e216.CCN                       AS CCN
   ,e216.BUDGET_GROUP              AS BUDGET_GROUP
   ,e216.YM                        AS STOCK_YM
   ,e216.ITEM                      AS ITEM
   ,e216.REVISION                  AS REVISION
   ,null                           AS QTY 
   FROM
     (SELECT MAX(YM) AS CUR_YYYYMM
            ,(CASE WHEN substr(MAX(YM),5,2) = '01' 
              THEN                                     -- 1月度の場合 
                SUBSTR(MAX(YM),1,4) * 100 - 100 + '12' -- 前月度(前年12月）
              ELSE                                     -- その他の月度
                MAX(YM) -1                             -- 前月度(1ヶ月前）
              END) AS PRV_YYYYMM
        FROM C_E216D
     ) cur,
 
     C_E216D e216                                -- 仕掛品収支表
     INNER JOIN ITEM_CCN ic
       ON ic.CCN = e216.CCN 
      AND ic.ITEM = e216.ITEM
      AND ic.REVISION = e216.REVISION
   WHERE
               ic.MAKE = 'Y'                     -- 仕掛品
      AND      ic.DELETED = ' '                  -- 削除対象外
      AND (    e216.YM = cur.CUR_YYYYMM          -- 当月
            OR e216.YM = cur.PRV_YYYYMM          -- 前月
           )
      AND (    e216.TOTAL_PROD_QTY    > 0        -- 生産総数
            OR e216.ACCEPTANCE_QTY    > 0        -- 受入数
            OR e216.LASTMON_STOCK_QTY > 0        -- 前月末在庫数
            OR e216.MOVE_ISSUE_QTY    < 0        -- 移動数量（受入）
          )
 )

/

COMMENT ON TABLE GLOVIA.C_X127V IS '仕掛品在庫(詳細)ビュー'
/

COMMENT ON COLUMN GLOVIA.C_X127V.CCN IS '会社コード'
/

COMMENT ON COLUMN GLOVIA.C_X127V.BUDGET_GROUP IS '予算単位コード'
/

COMMENT ON COLUMN GLOVIA.C_X127V.STOCK_YM IS '在庫年月'
/

COMMENT ON COLUMN GLOVIA.C_X127V.ITEM IS '品番'
/

COMMENT ON COLUMN GLOVIA.C_X127V.REVISION IS '版数'
/

COMMENT ON COLUMN GLOVIA.C_X127V.QTY IS '在庫数'
/
