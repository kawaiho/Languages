CREATE OR REPLACE VIEW C_X125V
    (CCN,ITEM,REVISION,ITEM_DESC,UM,MAKE,DIRECT_DIV,STD_COST)
AS
SELECT
  ic.CCN                       AS CCN
 ,ic.ITEM                      AS ITEM
 ,ic.REVISION                  AS REVISON
 ,i.DESCRIPTION                AS ITEM_DESC
 ,ic.BUY_UM                    AS UM
 ,ic.MAKE                      AS MAKE
 ,a105.DIRECT_DIV              AS DIRECT_DIV
 ,CASE WHEN ic.buy_um <> ic.stock_um THEN
      NVL(f103.SUM_VA_COST20, 0) * NVL(NVL(uis.um_itm_scalar, ugs.um_scalar), 0)
  ELSE
      NVL(f103.SUM_VA_COST20, 0)
  END AS STD_COST

FROM
  ITEM i
INNER JOIN ITEM_CCN ic
 ON i.ITEM = ic.ITEM 
AND i.REVISION = ic.REVISION 
INNER JOIN C_A105D a105
 ON ic.CCN = a105.CCN 
AND ic.ITEM = a105.ITEM 
AND ic.REVISION = a105.REVISION 
LEFT OUTER JOIN C_F103D f103
 ON ic.CCN = f103.CCN 
AND f103.BCR_TYPE = 'STD'
AND ic.ITEM = f103.ITEM 
AND ic.REVISION = f103.REVISION 
AND f103.BCR_ALT = ' '
LEFT JOIN um_itm_s uis                         -- [品目単位変換]
 ON uis.item       = ic.item
AND uis.revision   = ic.revision
AND uis.um_itm_in  = ic.buy_um
AND uis.um_itm_out = ic.stock_um
LEFT JOIN um_gen_s ugs                         -- [一般単位変換]
 ON ugs.um_in      = ic.buy_um
AND ugs.um_out     = ic.stock_um
--WHERE
--    a105.DIRECT_DIV = 'Y'
/
COMMENT ON TABLE C_X125V IS '品目標準原価ビュー'
/
COMMENT ON COLUMN C_X125V.CCN IS '会社コード'
/
COMMENT ON COLUMN C_X125V.ITEM IS '品番'
/
COMMENT ON COLUMN C_X125V.REVISION IS '版数'
/
COMMENT ON COLUMN C_X125V.ITEM_DESC IS '品名'
/
COMMENT ON COLUMN C_X125V.UM IS '単位'
/
COMMENT ON COLUMN C_X125V.MAKE IS '仕掛品フラグ'
/
COMMENT ON COLUMN C_X125V.DIRECT_DIV IS '直材フラグ'
/
COMMENT ON COLUMN C_X125V.STD_COST IS '標準単価'
/
