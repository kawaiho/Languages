CREATE OR REPLACE VIEW C_C117V
  (VENDOR, NAME, FW_NAME, USE_TYPE) 
AS 
select      loc.VENDOR
          , loc.NAME
          , utl_i18n.TRANSLITERATE( loc.NAME, 'kana_fwkatakana' ) as FW_NAME
          , nvl( substr( ad.USER_ALPHA1, 0, 2 ), ' ' ) as USE_TYPE
from        VEN_LOC loc
left join   C_A107D ad
  on        ad.VENDOR   = loc.VENDOR
        and ad.VEN_LOC  = loc.VEN_LOC
where       loc.VEN_LOC = ' '
        and loc.DELETED = ' '
order by    loc.VENDOR
/

COMMENT ON TABLE C_C117V IS '仕入先マスタVIEW'
/

COMMENT ON COLUMN C_C117V.VENDOR IS '仕入先'
/

COMMENT ON COLUMN C_C117V.NAME IS '名前'
/

COMMENT ON COLUMN C_C117V.FW_NAME IS '全角名前'
/

COMMENT ON COLUMN C_C117V.USE_TYPE IS '使用区分'
/
