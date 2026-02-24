CREATE OR REPLACE PACKAGE C_S9911Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICS連携ファイル作成処理
  概要   : TOPICS連携ファイルのフォーマットを作成する
  名前   : C_S9911Q
  履歴   :
    2017-10-13  FJ)K.YONEYAMA     新規作成  V1.000
    2018-03-01  FJ)K.YONEYAMA     更新      V2.000
            ・手配仕入先マスタの連携項目に「帳票発行データ連携フラグ」を追加
    2018-04-13  FJ)M.Hattori      更新      V3.000
            ・TOPICS納品書の連携項目に「前工程発行区分」を追加
*******************************************************************************/
  
  --------------------------------------
  -- 共通定義【送信ファイル】
  --------------------------------------
  -- 【フォーマットレコード】
  TYPE rec_format_type IS RECORD (   len        NUMBER(3)               -- 固定長ファイルの出力桁数(※DBの桁数ではない）
                                   , dummy      CHAR(1)                 -- ブランク文字
                                   , update_str CHAR(1) DEFAULT NULL    -- 修正文字
                                  );
  -- 【フォーマットテーブル】
  TYPE tbl_text_rec_type IS TABLE OF rec_format_type INDEX BY BINARY_INTEGER;
  
  --------------------------------------
  -- 共通定義【受信ファイル】
  --------------------------------------
  -- 【フォーマットレコード】
  TYPE rec_recv_format_type IS RECORD (   pos     NUMBER(5)       -- 切り取り開始位置
                                        , len     NUMBER(5)       -- 文字数
                                       );
  -- 【フォーマットテーブル】
  TYPE tbl_recv_format_type IS TABLE OF rec_recv_format_type INDEX BY BINARY_INTEGER;
  
  --------------------------------------
  -- ファンクション / プロシージャ定義
  --------------------------------------
  -- TOPICS連携ファイルのフォーマット作成
  FUNCTION fn_get_txtfile_format(
      p_mst_name        IN  VARCHAR2        -- 登録マスタ名
  ) RETURN tbl_text_rec_type;
  
    -- TOPICS受信ファイルのフォーマット作成
  FUNCTION fn_get_recv_file_format(
      p_format_type     IN  VARCHAR2        -- フォーマット種別
  ) RETURN tbl_recv_format_type;
  
END C_S9911Q;
/


CREATE OR REPLACE PACKAGE BODY C_S9911Q AS
  
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8)   := 'C_S9911Q';
  
  ----------------------------
  -- グローバル変数定義
  ----------------------------
  --【共通】
  g_const_char     C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数
  g_msg_id         C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID

/*******************************************************************************
  タイプ : ファンクション
  機能   : TOPICS連携ファイルのレコードフォーマットを取得
  概要   : 登録マスタ名より、連携ファイル登録で使用するレコードを作成して返す
           (テキストファイルに出力する時に使用するフォーマット)
  名前   : fn_get_txtfile_format
--------------------------------------------------------------------------------
  パラメタ一覧 :
    p_mst_name        : IN  マスタ登録名
--------------------------------------------------------------------------------
  戻り値
    指定した登録マスタのフォーマットレコード
*******************************************************************************/
FUNCTION fn_get_txtfile_format(
  p_mst_name       IN  VARCHAR2
)RETURN tbl_text_rec_type
IS
  v_tbl_wk      tbl_text_rec_type;
  v_blank_char  CHAR(1) := g_const_char('c_topics_blank_string').val;       -- TOPICS標準の空白文字;
  v_blank_num   CHAR(1) := g_const_char('c_topics_num_blank_string').val;   -- TOPICS標準の数値文字;
BEGIN
  /** TSVファイルに出力する項目の桁数と、固定長で埋める文字列を指定していく **/
  v_tbl_wk.DELETE;
  
  CASE p_mst_name
    WHEN  g_const_char('c_topics_file_shiire_mst').val THEN
    
       -- 手配仕入先マスタのフォーマットを作成
       -- TSVファイルの1番目のレコードの桁数と、固定長で埋める文字列を指定する
       ---------------------------------------------------------------
       -- 桁数                 ||   固定長を埋める文字列              
       ---------------------------------------------------------------
       v_tbl_wk(1).len  := 1;      v_tbl_wk(1).dummy  := v_blank_num;
       v_tbl_wk(2).len  := 5;      v_tbl_wk(2).dummy  := v_blank_num;
       v_tbl_wk(3).len  := 1;      v_tbl_wk(3).dummy  := v_blank_num;
       v_tbl_wk(4).len  := 1;      v_tbl_wk(4).dummy  := v_blank_char;
       v_tbl_wk(5).len  := 1;      v_tbl_wk(5).dummy  := v_blank_char;
       v_tbl_wk(6).len  := 5;      v_tbl_wk(6).dummy  := v_blank_char;
       v_tbl_wk(7).len  := 1;      v_tbl_wk(7).dummy  := v_blank_char;
       v_tbl_wk(8).len  := 2;      v_tbl_wk(8).dummy  := v_blank_char;
       v_tbl_wk(9).len  := 3;      v_tbl_wk(9).dummy  := v_blank_char;
       v_tbl_wk(10).len := 20;     v_tbl_wk(10).dummy := v_blank_char;
       -- No.11～20
       v_tbl_wk(11).len := 12;     v_tbl_wk(11).dummy := v_blank_char;
       v_tbl_wk(12).len := 12;     v_tbl_wk(12).dummy := v_blank_char;
       v_tbl_wk(13).len := 10;     v_tbl_wk(13).dummy := v_blank_char;
       v_tbl_wk(14).len := 6;      v_tbl_wk(14).dummy := v_blank_num;
       v_tbl_wk(15).len := 6;      v_tbl_wk(15).dummy := v_blank_num;
       v_tbl_wk(16).len := 6;      v_tbl_wk(16).dummy := v_blank_num;
       v_tbl_wk(17).len := 2;      v_tbl_wk(17).dummy := v_blank_num;
       v_tbl_wk(18).len := 2;      v_tbl_wk(18).dummy := v_blank_num;
       v_tbl_wk(19).len := 2;      v_tbl_wk(19).dummy := v_blank_num;
       v_tbl_wk(20).len := 6;      v_tbl_wk(20).dummy := v_blank_char;
       -- No.21～30
       v_tbl_wk(21).len := 3;      v_tbl_wk(21).dummy := v_blank_num;
       v_tbl_wk(22).len := 1;      v_tbl_wk(22).dummy := v_blank_num;
       v_tbl_wk(23).len := 1;      v_tbl_wk(23).dummy := v_blank_num;
       v_tbl_wk(24).len := 1;      v_tbl_wk(24).dummy := v_blank_num;
       v_tbl_wk(25).len := 1;      v_tbl_wk(25).dummy := v_blank_num;
       v_tbl_wk(26).len := 1;      v_tbl_wk(26).dummy := v_blank_num;
       v_tbl_wk(27).len := 1;      v_tbl_wk(27).dummy := v_blank_num;
       v_tbl_wk(28).len := 1;      v_tbl_wk(28).dummy := v_blank_num;
       v_tbl_wk(29).len := 1;      v_tbl_wk(29).dummy := v_blank_num;
       v_tbl_wk(30).len := 1;      v_tbl_wk(30).dummy := v_blank_num;
       -- No.31～40
       v_tbl_wk(31).len := 1;      v_tbl_wk(31).dummy := v_blank_num;
       v_tbl_wk(32).len := 1;      v_tbl_wk(32).dummy := v_blank_num;
       v_tbl_wk(33).len := 4;      v_tbl_wk(33).dummy := v_blank_char;
       v_tbl_wk(34).len := 1;      v_tbl_wk(34).dummy := v_blank_char;
       v_tbl_wk(35).len := 2;      v_tbl_wk(35).dummy := v_blank_char;
       v_tbl_wk(36).len := 3;      v_tbl_wk(36).dummy := v_blank_char;
       v_tbl_wk(37).len := 6;      v_tbl_wk(37).dummy := v_blank_num;
       v_tbl_wk(38).len := 6;      v_tbl_wk(38).dummy := v_blank_num;
       v_tbl_wk(39).len := 1;      v_tbl_wk(39).dummy := v_blank_num;
       v_tbl_wk(40).len := 1;      v_tbl_wk(40).dummy := v_blank_num;
       -- No.41～50
       v_tbl_wk(41).len := 6;      v_tbl_wk(41).dummy := v_blank_num;
       v_tbl_wk(42).len := 1;      v_tbl_wk(42).dummy := v_blank_num;
       v_tbl_wk(43).len := 6;      v_tbl_wk(43).dummy := v_blank_num;
       v_tbl_wk(44).len := 1;      v_tbl_wk(44).dummy := v_blank_num;
       v_tbl_wk(45).len := 1;      v_tbl_wk(45).dummy := v_blank_num;
       v_tbl_wk(46).len := 1;      v_tbl_wk(46).dummy := v_blank_num;
       v_tbl_wk(47).len := 1;      v_tbl_wk(47).dummy := v_blank_num;
       v_tbl_wk(48).len := 1;      v_tbl_wk(48).dummy := v_blank_num;
       v_tbl_wk(49).len := 1;      v_tbl_wk(49).dummy := v_blank_num;
       v_tbl_wk(50).len := 1;      v_tbl_wk(50).dummy := v_blank_num;
       -- No.51～60
       v_tbl_wk(51).len := 1;      v_tbl_wk(51).dummy := v_blank_num;
       v_tbl_wk(52).len := 1;      v_tbl_wk(52).dummy := v_blank_num;
       v_tbl_wk(53).len := 1;      v_tbl_wk(53).dummy := v_blank_num;
       v_tbl_wk(54).len := 1;      v_tbl_wk(54).dummy := v_blank_num;
       /* 2018-03-01  FJ)K.YONEYAMA  add-start     V2.000 */
       v_tbl_wk(55).len := 1;      v_tbl_wk(55).dummy := v_blank_num;
       /* 2018-03-01  FJ)K.YONEYAMA  add-end       V2.000 */
       /* 2018-03-01  FJ)K.YONEYAMA  update-start  V2.000 */
       --v_tbl_wk(55).len := 84;     v_tbl_wk(55).dummy := v_blank_char;
       v_tbl_wk(56).len := 83;     v_tbl_wk(56).dummy := v_blank_char;
       /* 2018-03-01  FJ)K.YONEYAMA  update-end    V2.000 */
       
    WHEN g_const_char('c_topics_file_kanban_add').val THEN
       -- かんばん登録のフォーマットを作成
       -- TSVファイルの1番目のレコードの桁数と、固定長で埋める文字列を指定する
       ---------------------------------------------------------------
       -- 桁数                 ||   固定長を埋める文字列              
       ---------------------------------------------------------------
       v_tbl_wk(1).len  := 1;      v_tbl_wk(1).dummy  := v_blank_num;
       v_tbl_wk(2).len  := 5;      v_tbl_wk(2).dummy  := v_blank_char;
       v_tbl_wk(3).len  := 1;      v_tbl_wk(3).dummy  := v_blank_char;
       v_tbl_wk(4).len  := 1;      v_tbl_wk(4).dummy  := v_blank_char;
       v_tbl_wk(5).len  := 1;      v_tbl_wk(5).dummy  := v_blank_char;
       v_tbl_wk(6).len  := 5;      v_tbl_wk(6).dummy  := v_blank_char;
       v_tbl_wk(7).len  := 1;      v_tbl_wk(7).dummy  := v_blank_char;
       v_tbl_wk(8).len  := 2;      v_tbl_wk(8).dummy  := v_blank_char;
       v_tbl_wk(9).len  := 3;      v_tbl_wk(9).dummy  := v_blank_char;
       v_tbl_wk(10).len := 4;      v_tbl_wk(10).dummy := v_blank_char;
       -- No.11～20
       v_tbl_wk(11).len := 20;     v_tbl_wk(11).dummy := v_blank_char;
       v_tbl_wk(12).len := 4;      v_tbl_wk(12).dummy := v_blank_char;
       v_tbl_wk(13).len := 12;     v_tbl_wk(13).dummy := v_blank_char;
       v_tbl_wk(14).len := 5;      v_tbl_wk(14).dummy := v_blank_num;
       v_tbl_wk(15).len := 5;      v_tbl_wk(15).dummy := v_blank_char;
       v_tbl_wk(16).len := 1;      v_tbl_wk(16).dummy := v_blank_char;
       v_tbl_wk(17).len := 1;      v_tbl_wk(17).dummy := v_blank_char;
       v_tbl_wk(18).len := 1;      v_tbl_wk(18).dummy := v_blank_num;
       v_tbl_wk(19).len := 10;     v_tbl_wk(19).dummy := v_blank_char;
       v_tbl_wk(20).len := 1;      v_tbl_wk(20).dummy := v_blank_char;
       -- No.21～30
       v_tbl_wk(21).len := 30;     v_tbl_wk(21).dummy := v_blank_char;
       v_tbl_wk(22).len := 5;      v_tbl_wk(22).dummy := v_blank_char;
       v_tbl_wk(23).len := 5;      v_tbl_wk(23).dummy := v_blank_num;
       v_tbl_wk(24).len := 1;      v_tbl_wk(24).dummy := v_blank_num;
       v_tbl_wk(25).len := 5;      v_tbl_wk(25).dummy := v_blank_char;
       v_tbl_wk(26).len := 1;      v_tbl_wk(26).dummy := v_blank_char;
       v_tbl_wk(27).len := 2;      v_tbl_wk(27).dummy := v_blank_num;
       v_tbl_wk(28).len := 4;      v_tbl_wk(28).dummy := v_blank_char;
       v_tbl_wk(29).len := 1;      v_tbl_wk(29).dummy := v_blank_char;
       v_tbl_wk(30).len := 5;      v_tbl_wk(30).dummy := v_blank_char;
       -- No.31～40
       v_tbl_wk(31).len := 1;      v_tbl_wk(31).dummy := v_blank_char;
       v_tbl_wk(32).len := 5;      v_tbl_wk(32).dummy := v_blank_char;
       v_tbl_wk(33).len := 1;      v_tbl_wk(33).dummy := v_blank_char;
       v_tbl_wk(34).len := 1;      v_tbl_wk(34).dummy := v_blank_char;
       v_tbl_wk(35).len := 4;      v_tbl_wk(35).dummy := v_blank_char;
       v_tbl_wk(36).len := 1;      v_tbl_wk(36).dummy := v_blank_char;
       v_tbl_wk(37).len := 4;      v_tbl_wk(37).dummy := v_blank_char;
       v_tbl_wk(38).len := 1;      v_tbl_wk(38).dummy := v_blank_char;
       v_tbl_wk(39).len := 4;      v_tbl_wk(39).dummy := v_blank_char;
       v_tbl_wk(40).len := 1;      v_tbl_wk(40).dummy := v_blank_char;
       -- No.41～50
       v_tbl_wk(41).len := 10;     v_tbl_wk(41).dummy := v_blank_num;
       v_tbl_wk(42).len := 5;      v_tbl_wk(42).dummy := v_blank_num;
       v_tbl_wk(43).len := 4;      v_tbl_wk(43).dummy := v_blank_num;
       v_tbl_wk(44).len := 3;      v_tbl_wk(44).dummy := v_blank_num;
       v_tbl_wk(45).len := 4;      v_tbl_wk(45).dummy := v_blank_num;
       v_tbl_wk(46).len := 5;      v_tbl_wk(46).dummy := v_blank_num;
       v_tbl_wk(47).len := 4;      v_tbl_wk(47).dummy := v_blank_num;
       v_tbl_wk(48).len := 4;      v_tbl_wk(48).dummy := v_blank_num;
       v_tbl_wk(49).len := 8;      v_tbl_wk(49).dummy := v_blank_num;
       v_tbl_wk(50).len := 4;      v_tbl_wk(50).dummy := v_blank_num;
       -- No.51～60
       v_tbl_wk(51).len := 8;      v_tbl_wk(51).dummy := v_blank_num;
       v_tbl_wk(52).len := 25;     v_tbl_wk(52).dummy := v_blank_char;
       v_tbl_wk(53).len := 25;     v_tbl_wk(53).dummy := v_blank_char;
       v_tbl_wk(54).len := 8;      v_tbl_wk(54).dummy := v_blank_char;
       v_tbl_wk(55).len := 4;      v_tbl_wk(55).dummy := v_blank_char;
       v_tbl_wk(56).len := 13;     v_tbl_wk(56).dummy := v_blank_char;
       
    WHEN g_const_char('c_topics_file_kanban_upd').val THEN
       -- かんばん変更のフォーマットを作成
       -- TSVファイルの1番目のレコードの桁数と、固定長で埋める文字列を指定する
       ---------------------------------------------------------------
       -- 桁数                 ||   固定長を埋める文字列              
       ---------------------------------------------------------------
       v_tbl_wk(1).len  := 1;      v_tbl_wk(1).dummy  := v_blank_char;
       v_tbl_wk(2).len  := 5;      v_tbl_wk(2).dummy  := v_blank_char;
       v_tbl_wk(3).len  := 1;      v_tbl_wk(3).dummy  := v_blank_char;
       v_tbl_wk(4).len  := 2;      v_tbl_wk(4).dummy  := v_blank_char;
       v_tbl_wk(5).len  := 3;      v_tbl_wk(5).dummy  := v_blank_char;
       v_tbl_wk(6).len  := 4;      v_tbl_wk(6).dummy  := v_blank_char;
       v_tbl_wk(7).len  := 1;      v_tbl_wk(7).dummy  := v_blank_char;
       v_tbl_wk(8).len  := 4;      v_tbl_wk(8).dummy  := v_blank_char;
       v_tbl_wk(9).len  := 20;     v_tbl_wk(9).dummy  := v_blank_char;
       v_tbl_wk(10).len := 1;      v_tbl_wk(10).dummy := v_blank_num;
       -- No.11～20
       v_tbl_wk(11).len := 6;      v_tbl_wk(11).dummy := v_blank_num;
       v_tbl_wk(12).len := 2;      v_tbl_wk(12).dummy := v_blank_num;
       v_tbl_wk(13).len := 4;      v_tbl_wk(13).dummy := v_blank_char;
       v_tbl_wk(14).len := 10;     v_tbl_wk(14).dummy := v_blank_char;
       v_tbl_wk(15).len := 1;      v_tbl_wk(15).dummy := v_blank_char;
       v_tbl_wk(16).len := 30;     v_tbl_wk(16).dummy := v_blank_char;
       v_tbl_wk(17).len := 8;      v_tbl_wk(17).dummy := v_blank_char;
       v_tbl_wk(18).len := 4;      v_tbl_wk(18).dummy := v_blank_char;
       v_tbl_wk(19).len := 93;     v_tbl_wk(19).dummy := v_blank_char;
       
    WHEN g_const_char('c_topics_file_syuyosu').val THEN
       -- 収容数変更のフォーマットを作成
       -- TSVファイルの1番目のレコードの桁数と、固定長で埋める文字列を指定する
       ---------------------------------------------------------------
       -- 桁数                 ||   固定長を埋める文字列              
       ---------------------------------------------------------------
       v_tbl_wk(1).len  := 1;      v_tbl_wk(1).dummy  := v_blank_char;
       v_tbl_wk(2).len  := 5;      v_tbl_wk(2).dummy  := v_blank_char;
       v_tbl_wk(3).len  := 1;      v_tbl_wk(3).dummy  := v_blank_char;
       v_tbl_wk(4).len  := 2;      v_tbl_wk(4).dummy  := v_blank_char;
       v_tbl_wk(5).len  := 3;      v_tbl_wk(5).dummy  := v_blank_char;
       v_tbl_wk(6).len  := 4;      v_tbl_wk(6).dummy  := v_blank_char;
       v_tbl_wk(7).len  := 1;      v_tbl_wk(7).dummy  := v_blank_char;
       v_tbl_wk(8).len  := 4;      v_tbl_wk(8).dummy  := v_blank_char;
       v_tbl_wk(9).len  := 20;     v_tbl_wk(9).dummy  := v_blank_char;
       v_tbl_wk(10).len := 5;      v_tbl_wk(10).dummy := v_blank_char;
       -- No.11～20
       v_tbl_wk(11).len := 5;      v_tbl_wk(11).dummy := v_blank_char;
       v_tbl_wk(12).len := 5;      v_tbl_wk(12).dummy := v_blank_char;
       v_tbl_wk(13).len := 1;      v_tbl_wk(13).dummy := v_blank_num;
       v_tbl_wk(14).len := 6;      v_tbl_wk(14).dummy := v_blank_num;
       v_tbl_wk(15).len := 2;      v_tbl_wk(15).dummy := v_blank_num;
       v_tbl_wk(16).len := 5;      v_tbl_wk(16).dummy := v_blank_num;
       v_tbl_wk(17).len := 5;      v_tbl_wk(17).dummy := v_blank_char;
       v_tbl_wk(18).len := 5;      v_tbl_wk(18).dummy := v_blank_num;
       v_tbl_wk(19).len := 20;     v_tbl_wk(19).dummy := v_blank_char;
       
     WHEN g_const_char('c_topics_file_maisu').val THEN
       -- かんばん設定枚数マスタのフォーマットを作成
       ---------------------------------------------------------------
       -- 桁数                 ||   固定長を埋める文字列              
       ---------------------------------------------------------------
       v_tbl_wk(1).len  := 1;      v_tbl_wk(1).dummy  := v_blank_char;
       v_tbl_wk(2).len  := 5;      v_tbl_wk(2).dummy  := v_blank_char;
       v_tbl_wk(3).len  := 1;      v_tbl_wk(3).dummy  := v_blank_char;
       v_tbl_wk(4).len  := 2;      v_tbl_wk(4).dummy  := v_blank_char;
       v_tbl_wk(5).len  := 3;      v_tbl_wk(5).dummy  := v_blank_char;
       v_tbl_wk(6).len  := 4;      v_tbl_wk(6).dummy  := v_blank_char;
       v_tbl_wk(7).len  := 1;      v_tbl_wk(7).dummy  := v_blank_char;
       v_tbl_wk(8).len  := 4;      v_tbl_wk(8).dummy  := v_blank_char;
       v_tbl_wk(9).len  := 20;     v_tbl_wk(9).dummy  := v_blank_char;
       v_tbl_wk(10).len := 5;      v_tbl_wk(10).dummy := v_blank_num;
       -- No.11～20
       v_tbl_wk(11).len := 4;      v_tbl_wk(11).dummy := v_blank_char;
       v_tbl_wk(12).len := 6;      v_tbl_wk(12).dummy := v_blank_char;
       v_tbl_wk(13).len := 4;      v_tbl_wk(13).dummy := v_blank_char;
       v_tbl_wk(14).len := 8;      v_tbl_wk(14).dummy := v_blank_char;
       v_tbl_wk(15).len := 6;      v_tbl_wk(15).dummy := v_blank_char;
       v_tbl_wk(16).len := 4;      v_tbl_wk(16).dummy := v_blank_char;
       v_tbl_wk(17).len := 8;      v_tbl_wk(17).dummy := v_blank_char;
       v_tbl_wk(18).len := 6;      v_tbl_wk(18).dummy := v_blank_char;
       v_tbl_wk(19).len := 4;      v_tbl_wk(19).dummy := v_blank_num;
       v_tbl_wk(20).len := 8;      v_tbl_wk(20).dummy := v_blank_num;
       -- No.21
       v_tbl_wk(21).len := 46;     v_tbl_wk(21).dummy := v_blank_char;
       
       
  END CASE;
  
  RETURN v_tbl_wk;

END fn_get_txtfile_format;


/*******************************************************************************
  タイプ : ファンクション
  機能   : TOPICS受信ファイルのフォーマットを取得
  概要   : TOPICS受信ファイルの項目毎に文字列の切り取り位置を作成して返す
           (テキストファイルから項目の値を抜き出す時に使用するフォーマット)
  名前   : fn_get_recv_file_format
--------------------------------------------------------------------------------
  パラメタ一覧 :
    p_format_type   : IN  フォーマット種別
--------------------------------------------------------------------------------
  戻り値
    固定長ファイルから項目毎に切り出す位置を指定したフォーマットレコード
*******************************************************************************/
FUNCTION fn_get_recv_file_format(
    p_format_type     IN  VARCHAR2        -- フォーマット種別
)RETURN tbl_recv_format_type
IS
  v_tbl_wk      tbl_recv_format_type;
BEGIN
  /** TSVファイルに出力する項目の桁数と、固定長で埋める文字列を指定していく **/
  v_tbl_wk.DELETE;
  
  CASE p_format_type
    WHEN  g_const_char('c_type_nouhin').val THEN
       
       -- 納品書の固定長フォーマットを作成
       -------------------------------------------------------------
       -- 切り取り開始位置         ||  文字数                       
       -------------------------------------------------------------
       v_tbl_wk(1).pos   := 1;           v_tbl_wk(1).len   := 1;
       v_tbl_wk(2).pos   := 2;           v_tbl_wk(2).len   := 5;
       v_tbl_wk(3).pos   := 7;           v_tbl_wk(3).len   := 1;
       v_tbl_wk(4).pos   := 8;           v_tbl_wk(4).len   := 2;
       v_tbl_wk(5).pos   := 10;          v_tbl_wk(5).len   := 3;
       v_tbl_wk(6).pos   := 13;          v_tbl_wk(6).len   := 8;
       v_tbl_wk(7).pos   := 21;          v_tbl_wk(7).len   := 2;
       v_tbl_wk(8).pos   := 23;          v_tbl_wk(8).len   := 5;
       v_tbl_wk(9).pos   := 28;          v_tbl_wk(9).len   := 4;
       v_tbl_wk(10).pos  := 32;          v_tbl_wk(10).len  := 1;
       
       v_tbl_wk(11).pos  := 33;          v_tbl_wk(11).len  := 8;
       v_tbl_wk(12).pos  := 41;          v_tbl_wk(12).len  := 1;
       v_tbl_wk(13).pos  := 42;          v_tbl_wk(13).len  := 10;
       v_tbl_wk(14).pos  := 52;          v_tbl_wk(14).len  := 5;
       v_tbl_wk(15).pos  := 57;          v_tbl_wk(15).len  := 10;
       v_tbl_wk(16).pos  := 67;          v_tbl_wk(16).len  := 5;
       v_tbl_wk(17).pos  := 72;          v_tbl_wk(17).len  := 5;
       v_tbl_wk(18).pos  := 77;          v_tbl_wk(18).len  := 10;
       v_tbl_wk(19).pos  := 87;          v_tbl_wk(19).len  := 5;
       v_tbl_wk(20).pos  := 92;          v_tbl_wk(20).len  := 5;
       
       v_tbl_wk(21).pos  := 97;          v_tbl_wk(21).len  := 20;
       v_tbl_wk(22).pos  := 117;         v_tbl_wk(22).len  := 12;
       v_tbl_wk(23).pos  := 129;         v_tbl_wk(23).len  := 20;
       v_tbl_wk(24).pos  := 149;         v_tbl_wk(24).len  := 12;
       v_tbl_wk(25).pos  := 161;         v_tbl_wk(25).len  := 20;
       v_tbl_wk(26).pos  := 181;         v_tbl_wk(26).len  := 12;
       v_tbl_wk(27).pos  := 193;         v_tbl_wk(27).len  := 12;
       v_tbl_wk(28).pos  := 205;         v_tbl_wk(28).len  := 12;
       v_tbl_wk(29).pos  := 217;         v_tbl_wk(29).len  := 12;
       v_tbl_wk(30).pos  := 229;         v_tbl_wk(30).len  := 8;
       
       v_tbl_wk(31).pos  := 237;         v_tbl_wk(31).len  := 2;
       v_tbl_wk(32).pos  := 239;         v_tbl_wk(32).len  := 8;
       v_tbl_wk(33).pos  := 247;         v_tbl_wk(33).len  := 40;
       v_tbl_wk(34).pos  := 287;         v_tbl_wk(34).len  := 40;
       v_tbl_wk(35).pos  := 327;         v_tbl_wk(35).len  := 40;
       v_tbl_wk(36).pos  := 367;         v_tbl_wk(36).len  := 40;
       v_tbl_wk(37).pos  := 407;         v_tbl_wk(37).len  := 2;
       v_tbl_wk(38).pos  := 409;         v_tbl_wk(38).len  := 1;
       v_tbl_wk(39).pos  := 410;         v_tbl_wk(39).len  := 1;
       v_tbl_wk(40).pos  := 411;         v_tbl_wk(40).len  := 8;
       
       v_tbl_wk(41).pos  := 419;         v_tbl_wk(41).len  := 4;
       v_tbl_wk(42).pos  := 423;         v_tbl_wk(42).len  := 2;
       v_tbl_wk(43).pos  := 425;         v_tbl_wk(43).len  := 2;
       v_tbl_wk(44).pos  := 427;         v_tbl_wk(44).len  := 3;
       v_tbl_wk(45).pos  := 430;         v_tbl_wk(45).len  := 2;
       v_tbl_wk(46).pos  := 432;         v_tbl_wk(46).len  := 25;
       v_tbl_wk(47).pos  := 457;         v_tbl_wk(47).len  := 10;
       v_tbl_wk(48).pos  := 467;         v_tbl_wk(48).len  := 17;
       v_tbl_wk(49).pos  := 484;         v_tbl_wk(49).len  := 8;
       v_tbl_wk(50).pos  := 492;         v_tbl_wk(50).len  := 4;
       
       v_tbl_wk(51).pos  := 496;         v_tbl_wk(51).len  := 8;
       v_tbl_wk(52).pos  := 504;         v_tbl_wk(52).len  := 30;
       v_tbl_wk(53).pos  := 534;         v_tbl_wk(53).len  := 70;
       v_tbl_wk(54).pos  := 604;         v_tbl_wk(54).len  := 1;
       v_tbl_wk(55).pos  := 605;         v_tbl_wk(55).len  := 8;
       v_tbl_wk(56).pos  := 613;         v_tbl_wk(56).len  := 4;
       v_tbl_wk(57).pos  := 617;         v_tbl_wk(57).len  := 2;
       v_tbl_wk(58).pos  := 619;         v_tbl_wk(58).len  := 25;
       v_tbl_wk(59).pos  := 644;         v_tbl_wk(59).len  := 10;
       v_tbl_wk(60).pos  := 654;         v_tbl_wk(60).len  := 17;
       
       v_tbl_wk(61).pos  := 671;         v_tbl_wk(61).len  := 8;
       v_tbl_wk(62).pos  := 679;         v_tbl_wk(62).len  := 4;
       v_tbl_wk(63).pos  := 683;         v_tbl_wk(63).len  := 8;
       v_tbl_wk(64).pos  := 691;         v_tbl_wk(64).len  := 30;
       v_tbl_wk(65).pos  := 721;         v_tbl_wk(65).len  := 70;
       v_tbl_wk(66).pos  := 791;         v_tbl_wk(66).len  := 1;
       v_tbl_wk(67).pos  := 792;         v_tbl_wk(67).len  := 8;
       v_tbl_wk(68).pos  := 800;         v_tbl_wk(68).len  := 4;
       v_tbl_wk(69).pos  := 804;         v_tbl_wk(69).len  := 2;
       v_tbl_wk(70).pos  := 806;         v_tbl_wk(70).len  := 25;
       
       v_tbl_wk(71).pos  := 831;         v_tbl_wk(71).len  := 10;
       v_tbl_wk(72).pos  := 841;         v_tbl_wk(72).len  := 17;
       v_tbl_wk(73).pos  := 858;         v_tbl_wk(73).len  := 8;
       v_tbl_wk(74).pos  := 866;         v_tbl_wk(74).len  := 4;
       v_tbl_wk(75).pos  := 870;         v_tbl_wk(75).len  := 8;
       v_tbl_wk(76).pos  := 878;         v_tbl_wk(76).len  := 30;
       v_tbl_wk(77).pos  := 908;         v_tbl_wk(77).len  := 70;
       v_tbl_wk(78).pos  := 978;         v_tbl_wk(78).len  := 1;
       v_tbl_wk(79).pos  := 979;         v_tbl_wk(79).len  := 8;
       v_tbl_wk(80).pos  := 987;         v_tbl_wk(80).len  := 4;
       
       v_tbl_wk(81).pos  := 991;         v_tbl_wk(81).len  := 2;
       v_tbl_wk(82).pos  := 993;         v_tbl_wk(82).len  := 25;
       v_tbl_wk(83).pos  := 1018;        v_tbl_wk(83).len  := 10;
       v_tbl_wk(84).pos  := 1028;        v_tbl_wk(84).len  := 17;
       v_tbl_wk(85).pos  := 1045;        v_tbl_wk(85).len  := 8;
       v_tbl_wk(86).pos  := 1053;        v_tbl_wk(86).len  := 4;
       v_tbl_wk(87).pos  := 1057;        v_tbl_wk(87).len  := 8;
       v_tbl_wk(88).pos  := 1065;        v_tbl_wk(88).len  := 30;
       v_tbl_wk(89).pos  := 1095;        v_tbl_wk(89).len  := 70;
       v_tbl_wk(90).pos  := 1165;        v_tbl_wk(90).len  := 1;
       
       v_tbl_wk(91).pos  := 1166;        v_tbl_wk(91).len  := 8;
       v_tbl_wk(92).pos  := 1174;        v_tbl_wk(92).len  := 4;
       v_tbl_wk(93).pos  := 1178;        v_tbl_wk(93).len  := 2;
       v_tbl_wk(94).pos  := 1180;        v_tbl_wk(94).len  := 25;
       v_tbl_wk(95).pos  := 1205;        v_tbl_wk(95).len  := 10;
       v_tbl_wk(96).pos  := 1215;        v_tbl_wk(96).len  := 17;
       v_tbl_wk(97).pos  := 1232;        v_tbl_wk(97).len  := 8;
       v_tbl_wk(98).pos  := 1240;        v_tbl_wk(98).len  := 4;
       v_tbl_wk(99).pos  := 1244;        v_tbl_wk(99).len  := 8;
       v_tbl_wk(100).pos := 1252;        v_tbl_wk(100).len := 30;
       
       v_tbl_wk(101).pos := 1282;        v_tbl_wk(101).len := 70;
       v_tbl_wk(102).pos := 1352;        v_tbl_wk(102).len := 1;
       v_tbl_wk(103).pos := 1353;        v_tbl_wk(103).len := 8;
       v_tbl_wk(104).pos := 1361;        v_tbl_wk(104).len := 4;
       v_tbl_wk(105).pos := 1365;        v_tbl_wk(105).len := 2;
       v_tbl_wk(106).pos := 1367;        v_tbl_wk(106).len := 25;
       v_tbl_wk(107).pos := 1392;        v_tbl_wk(107).len := 10;
       v_tbl_wk(108).pos := 1402;        v_tbl_wk(108).len := 17;
       v_tbl_wk(109).pos := 1419;        v_tbl_wk(109).len := 8;
       v_tbl_wk(110).pos := 1427;        v_tbl_wk(110).len := 4;
       
       v_tbl_wk(111).pos := 1431;        v_tbl_wk(111).len := 8;
       v_tbl_wk(112).pos := 1439;        v_tbl_wk(112).len := 30;
       v_tbl_wk(113).pos := 1469;        v_tbl_wk(113).len := 70;
       v_tbl_wk(114).pos := 1539;        v_tbl_wk(114).len := 1;
       v_tbl_wk(115).pos := 1540;        v_tbl_wk(115).len := 8;
       v_tbl_wk(116).pos := 1548;        v_tbl_wk(116).len := 4;
       v_tbl_wk(117).pos := 1552;        v_tbl_wk(117).len := 2;
       v_tbl_wk(118).pos := 1554;        v_tbl_wk(118).len := 25;
       v_tbl_wk(119).pos := 1579;        v_tbl_wk(119).len := 10;
       v_tbl_wk(120).pos := 1589;        v_tbl_wk(120).len := 17;
       
       v_tbl_wk(121).pos := 1606;        v_tbl_wk(121).len := 8;
       v_tbl_wk(122).pos := 1614;        v_tbl_wk(122).len := 4;
       v_tbl_wk(123).pos := 1618;        v_tbl_wk(123).len := 8;
       v_tbl_wk(124).pos := 1626;        v_tbl_wk(124).len := 30;
       v_tbl_wk(125).pos := 1656;        v_tbl_wk(125).len := 70;
       v_tbl_wk(126).pos := 1726;        v_tbl_wk(126).len := 1;
       v_tbl_wk(127).pos := 1727;        v_tbl_wk(127).len := 8;
       v_tbl_wk(128).pos := 1735;        v_tbl_wk(128).len := 4;
       v_tbl_wk(129).pos := 1739;        v_tbl_wk(129).len := 2;
       v_tbl_wk(130).pos := 1741;        v_tbl_wk(130).len := 25;
       
       v_tbl_wk(131).pos := 1766;        v_tbl_wk(131).len := 10;
       v_tbl_wk(132).pos := 1776;        v_tbl_wk(132).len := 17;
       v_tbl_wk(133).pos := 1793;        v_tbl_wk(133).len := 8;
       v_tbl_wk(134).pos := 1801;        v_tbl_wk(134).len := 4;
       v_tbl_wk(135).pos := 1805;        v_tbl_wk(135).len := 8;
       v_tbl_wk(136).pos := 1813;        v_tbl_wk(136).len := 30;
       v_tbl_wk(137).pos := 1843;        v_tbl_wk(137).len := 70;
       v_tbl_wk(138).pos := 1913;        v_tbl_wk(138).len := 1;
       v_tbl_wk(139).pos := 1914;        v_tbl_wk(139).len := 8;
       v_tbl_wk(140).pos := 1922;        v_tbl_wk(140).len := 4;
       
       v_tbl_wk(141).pos := 1926;        v_tbl_wk(141).len := 2;
       v_tbl_wk(142).pos := 1928;        v_tbl_wk(142).len := 25;
       v_tbl_wk(143).pos := 1953;        v_tbl_wk(143).len := 10;
       v_tbl_wk(144).pos := 1963;        v_tbl_wk(144).len := 17;
       v_tbl_wk(145).pos := 1980;        v_tbl_wk(145).len := 8;
       v_tbl_wk(146).pos := 1988;        v_tbl_wk(146).len := 4;
       v_tbl_wk(147).pos := 1992;        v_tbl_wk(147).len := 8;
       v_tbl_wk(148).pos := 2000;        v_tbl_wk(148).len := 30;
       v_tbl_wk(149).pos := 2030;        v_tbl_wk(149).len := 70;
       v_tbl_wk(150).pos := 2100;        v_tbl_wk(150).len := 1;
       
       v_tbl_wk(151).pos := 2101;        v_tbl_wk(151).len := 8;
       v_tbl_wk(152).pos := 2109;        v_tbl_wk(152).len := 4;
       v_tbl_wk(153).pos := 2113;        v_tbl_wk(153).len := 2;
       v_tbl_wk(154).pos := 2115;        v_tbl_wk(154).len := 25;
       v_tbl_wk(155).pos := 2140;        v_tbl_wk(155).len := 10;
       v_tbl_wk(156).pos := 2150;        v_tbl_wk(156).len := 17;
       v_tbl_wk(157).pos := 2167;        v_tbl_wk(157).len := 8;
       v_tbl_wk(158).pos := 2175;        v_tbl_wk(158).len := 4;
       v_tbl_wk(159).pos := 2179;        v_tbl_wk(159).len := 8;
       v_tbl_wk(160).pos := 2187;        v_tbl_wk(160).len := 30;
       
       v_tbl_wk(161).pos := 2217;        v_tbl_wk(161).len := 70;
       v_tbl_wk(162).pos := 2287;        v_tbl_wk(162).len := 1;
       v_tbl_wk(163).pos := 2288;        v_tbl_wk(163).len := 8;
       v_tbl_wk(164).pos := 2296;        v_tbl_wk(164).len := 4;
       v_tbl_wk(165).pos := 2300;        v_tbl_wk(165).len := 1;        -- V3.000 Add 前工程発行区分
       v_tbl_wk(166).pos := 2301;        v_tbl_wk(166).len := 100;      -- V3.000 Upd
       
     WHEN  g_const_char('c_type_kanban').val THEN
       
       -- かんばんの固定長フォーマットを作成
       ------------------------------------------------------------------
       -- 切り取り開始位置              ||  文字数                       
       ------------------------------------------------------------------
       v_tbl_wk(1).pos    := 1;             v_tbl_wk(1).len    := 5;
       v_tbl_wk(2).pos    := 6;             v_tbl_wk(2).len    := 1;
       v_tbl_wk(3).pos    := 7;             v_tbl_wk(3).len    := 1;
       v_tbl_wk(4).pos    := 8;             v_tbl_wk(4).len    := 5;
       v_tbl_wk(5).pos    := 13;            v_tbl_wk(5).len    := 1;
       v_tbl_wk(6).pos    := 14;            v_tbl_wk(6).len    := 2;
       v_tbl_wk(7).pos    := 16;            v_tbl_wk(7).len    := 3;
       v_tbl_wk(8).pos    := 19;            v_tbl_wk(8).len    := 4;
       v_tbl_wk(9).pos    := 23;            v_tbl_wk(9).len    := 20;
       v_tbl_wk(10).pos   := 43;            v_tbl_wk(10).len   := 8;

       v_tbl_wk(11).pos   := 51;            v_tbl_wk(11).len   := 2;
       v_tbl_wk(12).pos   := 53;            v_tbl_wk(12).len   := 5;
       v_tbl_wk(13).pos   := 58;            v_tbl_wk(13).len   := 4;
       v_tbl_wk(14).pos   := 62;            v_tbl_wk(14).len   := 1;
       v_tbl_wk(15).pos   := 63;            v_tbl_wk(15).len   := 8;
       v_tbl_wk(16).pos   := 71;            v_tbl_wk(16).len   := 4;
       v_tbl_wk(17).pos   := 75;            v_tbl_wk(17).len   := 8;
       v_tbl_wk(18).pos   := 83;            v_tbl_wk(18).len   := 8;
       v_tbl_wk(19).pos   := 91;            v_tbl_wk(19).len   := 10;
       v_tbl_wk(20).pos   := 101;           v_tbl_wk(20).len   := 5;

       v_tbl_wk(21).pos   := 106;           v_tbl_wk(21).len   := 10;
       v_tbl_wk(22).pos   := 116;           v_tbl_wk(22).len   := 5;
       v_tbl_wk(23).pos   := 121;           v_tbl_wk(23).len   := 10;
       v_tbl_wk(24).pos   := 131;           v_tbl_wk(24).len   := 5;
       v_tbl_wk(25).pos   := 136;           v_tbl_wk(25).len   := 10;
       v_tbl_wk(26).pos   := 146;           v_tbl_wk(26).len   := 5;
       v_tbl_wk(27).pos   := 151;           v_tbl_wk(27).len   := 5;
       v_tbl_wk(28).pos   := 156;           v_tbl_wk(28).len   := 10;
       v_tbl_wk(29).pos   := 166;           v_tbl_wk(29).len   := 5;
       v_tbl_wk(30).pos   := 171;           v_tbl_wk(30).len   := 5;

       v_tbl_wk(31).pos   := 176;           v_tbl_wk(31).len   := 20;
       v_tbl_wk(32).pos   := 196;           v_tbl_wk(32).len   := 12;
       v_tbl_wk(33).pos   := 208;           v_tbl_wk(33).len   := 20;
       v_tbl_wk(34).pos   := 228;           v_tbl_wk(34).len   := 12;
       v_tbl_wk(35).pos   := 240;           v_tbl_wk(35).len   := 20;
       v_tbl_wk(36).pos   := 260;           v_tbl_wk(36).len   := 12;
       v_tbl_wk(37).pos   := 272;           v_tbl_wk(37).len   := 12;
       v_tbl_wk(38).pos   := 284;           v_tbl_wk(38).len   := 25;
       v_tbl_wk(39).pos   := 309;           v_tbl_wk(39).len   := 10;
       v_tbl_wk(40).pos   := 319;           v_tbl_wk(40).len   := 8;

       v_tbl_wk(41).pos   := 327;           v_tbl_wk(41).len   := 30;
       v_tbl_wk(42).pos   := 357;           v_tbl_wk(42).len   := 10;
       v_tbl_wk(43).pos   := 367;           v_tbl_wk(43).len   := 2;
       v_tbl_wk(44).pos   := 369;           v_tbl_wk(44).len   := 1;
       v_tbl_wk(45).pos   := 370;           v_tbl_wk(45).len   := 1;
       v_tbl_wk(46).pos   := 371;           v_tbl_wk(46).len   := 12;
       v_tbl_wk(47).pos   := 383;           v_tbl_wk(47).len   := 8;
       v_tbl_wk(48).pos   := 391;           v_tbl_wk(48).len   := 4;
       v_tbl_wk(49).pos   := 395;           v_tbl_wk(49).len   := 2;
       v_tbl_wk(50).pos   := 397;           v_tbl_wk(50).len   := 10;

       v_tbl_wk(51).pos   := 407;           v_tbl_wk(51).len   := 17;
       v_tbl_wk(52).pos   := 424;           v_tbl_wk(52).len   := 4;
       v_tbl_wk(53).pos   := 428;           v_tbl_wk(53).len   := 17;
       v_tbl_wk(54).pos   := 445;           v_tbl_wk(54).len   := 1;
       v_tbl_wk(55).pos   := 446;           v_tbl_wk(55).len   := 8;
       v_tbl_wk(56).pos   := 454;           v_tbl_wk(56).len   := 100;
       v_tbl_wk(57).pos   := 554;           v_tbl_wk(57).len   := 4;
       v_tbl_wk(58).pos   := 558;           v_tbl_wk(58).len   := 4;
       v_tbl_wk(59).pos   := 562;           v_tbl_wk(59).len   := 4;
       v_tbl_wk(60).pos   := 566;           v_tbl_wk(60).len   := 4;

       v_tbl_wk(61).pos   := 570;           v_tbl_wk(61).len   := 4;
       v_tbl_wk(62).pos   := 574;           v_tbl_wk(62).len   := 18;
       v_tbl_wk(63).pos   := 592;           v_tbl_wk(63).len   := 18;
       v_tbl_wk(64).pos   := 610;           v_tbl_wk(64).len   := 18;
       v_tbl_wk(65).pos   := 628;           v_tbl_wk(65).len   := 16;
       v_tbl_wk(66).pos   := 644;           v_tbl_wk(66).len   := 10;
       v_tbl_wk(67).pos   := 654;           v_tbl_wk(67).len   := 16;
       v_tbl_wk(68).pos   := 670;           v_tbl_wk(68).len   := 10;
       v_tbl_wk(69).pos   := 680;           v_tbl_wk(69).len   := 16;
       v_tbl_wk(70).pos   := 696;           v_tbl_wk(70).len   := 10;

       v_tbl_wk(71).pos   := 706;           v_tbl_wk(71).len   := 95;
     
  END CASE;
  
  RETURN v_tbl_wk;

END fn_get_recv_file_format;


END C_S9911Q;
/
show error