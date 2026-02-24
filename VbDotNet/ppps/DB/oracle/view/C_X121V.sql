CREATE OR REPLACE VIEW GLOVIA.C_X121V
	(CCN, ITEM, REVISION, MAS_LOC, LOCATION, BIN, QTY) 
AS 
SELECT
   DISTINCT
    xx.CCN                     AS CCN
   ,xx.ITEM                    AS ITEM
   ,xx.REVISION                AS REVISION
   ,xx.MAS_LOC                 AS MAS_LOC
   ,xx.LOCATION                AS LOCATION
   ,xx.BIN                     AS BIN
   ,null                       AS QTY

FROM
 (SELECT 
    e217.CCN
   ,e217.ITEM
   ,e217.REVISION
   ,e217.MAS_LOC
   ,x114.LOCATION
   ,x114.BIN
   
   FROM
     (SELECT MAX(YM) AS CUR_YYYYMM
            ,(CASE WHEN substr(MAX(YM),5,2) = '01' 
              THEN                                   -- 1月度の場合 
                SUBSTR(MAX(YM),1,4)*100 - 100 + '12' -- 前月度(前年12月）
              ELSE                                   -- その他の月度
                MAX(YM) -1                           -- 前月度(1ヶ月前）
              END) AS PRV_YYYYMM
        FROM C_E217D
     ) cur,
     C_E217D e217                                  -- 材料収支表
     INNER JOIN ITEM_CCN ic
        ON ic.CCN = e217.CCN
       AND ic.ITEM = e217.ITEM
       AND ic.REVISION = e217.REVISION

     INNER JOIN C_X114D x114                      -- 予算単位ロケーション紐付けマスタ
        ON x114.CCN = e217.CCN
       AND x114.BUDGET_GROUP = e217.BUDGET_GROUP  
       AND x114.BIN = ' '                         -- 製造ロケーション

    WHERE
          ic.MAKE = ' '                           -- 仕掛品
      AND ic.DELETED = ' '                        -- 削除対象外
      AND (    e217.YM = cur.CUR_YYYYMM           -- 当月
            OR e217.YM = cur.PRV_YYYYMM           -- 前月
           )
      AND (    e217.ACCEPTANCE_QTY    > 0        -- 受入数
            OR e217.CONSUMPTION       > 0        -- 消費数
            OR e217.LASTMON_STOCK_QTY > 0        -- 前月末在庫数
            OR e217.MOVE_ISSUE_QTY    < 0        -- 移動数量（受入）
            )
  ) xx
    
/
COMMENT ON TABLE GLOVIA.C_X121V IS '材料在庫(詳細)ビュー'
/

COMMENT ON COLUMN GLOVIA.C_X121V.CCN IS '会社コード'
/

COMMENT ON COLUMN GLOVIA.C_X121V.ITEM IS '品目'
/

COMMENT ON COLUMN GLOVIA.C_X121V.REVISION IS '版数'
/

COMMENT ON COLUMN GLOVIA.C_X121V.MAS_LOC IS 'マスターLOC'
/

COMMENT ON COLUMN GLOVIA.C_X121V.LOCATION IS 'ロケーション'
/

COMMENT ON COLUMN GLOVIA.C_X121V.BIN IS '棚'
/

COMMENT ON COLUMN GLOVIA.C_X121V.QTY IS '在庫数'
/
