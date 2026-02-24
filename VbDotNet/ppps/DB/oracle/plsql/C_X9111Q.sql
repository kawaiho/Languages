CREATE OR REPLACE PACKAGE GLOVIA.C_X9111Q
IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : メール送信ヘルパー
  概要   : 添付ファイル付きメール送信を行う
  名前   : C_X9111Q
  履歴   :
    2015-03-19  FW)SHIMIZU  新規作成  V1.000
*******************************************************************************/

  -- SMTP接続先サーバ
  c_mailhost VARCHAR2(64) := '127.0.0.1';
  
  -- SMTP接続先ポート
  c_mailport NUMBER := 25;

  -- メールアドレスの情報
  TYPE mail_address IS RECORD(
    
    -- アドレスの表記、不要ならばNULL
    description VARCHAR2(64),
    
    -- アドレス.(RFCでは、メールアドレスは全体で256文字)
    email VARCHAR2(256)
  );
  
  -- メールアドレス情報のリスト
  TYPE mail_address_list IS TABLE OF mail_address INDEX BY binary_integer; 

  -- 添付ファイル情報
  TYPE attached_file IS RECORD(

    -- 添付ファイル名.
    -- UTF8/16進数でのエンコードで出力される.
    file_name VARCHAR2(256),
    
    -- コンテンツタイプ.
    -- text/csvとか、application/octet-streamなど。
    content_type VARCHAR2(48),
    
    -- 添付ファイルとするバイナリデータ
    content BLOB
  );
  
  -- 複数添付ファイル
  TYPE attached_files IS TABLE OF attached_file INDEX BY binary_integer;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : メール送信(添付ファイルなし)
  概要   : 添付ファイルなしのメールを送信する。
  名前   : pr_send_mail
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mailhost          : IN  SMTPサーバのホスト
    p_mailport          : IN  SMTPサーバのポート
    p_from              : IN  送信元メールアドレス
    p_to_list           : IN  送信先メールアドレスリスト
    p_cc_list           : IN  CCメールアドレスリスト
    p_bcc_list          : IN  BCCメールアドレスリスト
    p_subject           : IN  件名
    p_message           : IN  本文
*******************************************************************************/
PROCEDURE pr_send_mail(
  p_mailhost	IN  VARCHAR2,
  p_mailport	IN  NUMBER,
  p_from	IN  mail_address,
  p_to_list	IN  mail_address_list,
  p_cc_list	IN  mail_address_list,
  p_bcc_list	IN  mail_address_list,
  p_subject	IN  VARCHAR2,
  p_message	IN  VARCHAR2);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 添付ファイルありメール送信
  概要   : 添付ファイル(複数指定可能)付きのメールを送信する。
  名前   : pr_send_mail_with_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mailhost          : IN  SMTPサーバのホスト
    p_mailport          : IN  SMTPサーバのポート
    p_from              : IN  送信元メールアドレス
    p_to_list           : IN  送信先メールアドレスリスト
    p_cc_list           : IN  CCメールアドレスリスト
    p_bcc_list          : IN  BCCメールアドレスリスト
    p_subject           : IN  件名
    p_message           : IN  本文
    p_files             : IN  添付ファイル情報のリスト、空の場合は添付なし
*******************************************************************************/
PROCEDURE pr_send_mail_with_file(
  p_mailhost	IN  VARCHAR2,
  p_mailport	IN  NUMBER,
  p_from	IN  mail_address,
  p_to_list	IN  mail_address_list,
  p_cc_list	IN  mail_address_list,
  p_bcc_list	IN  mail_address_list,
  p_subject	IN  VARCHAR2,
  p_message	IN  VARCHAR2,
  p_files	IN  attached_files);

END C_X9111Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_X9111Q
IS

  -- グローバル定数
  -- プログラム名
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9111Q';
  -- UTF8のOracle表現
  c_utf8		CONSTANT VARCHAR2(8) := 'AL32UTF8';
  -- 改行コード
  c_crlf		CONSTANT VARCHAR2(2) := CHR(13) || CHR(10);
  -- タブコード
  c_tab			CONSTANT VARCHAR2(1) := CHR(9);
  -- デバッグフラグ（リリース時は'Y'以外に変更すること）
  c_debug		CONSTANT VARCHAR2(1) := 'Y';

  -- グローバル変数
  -- UTL_SMTPのハンドル
  g_smtp_handle		utl_smtp.connection;

PROCEDURE debug_print(
  p_msg VARCHAR2
)
IS
BEGIN
  IF c_debug = 'Y' THEN
    DBMS_OUTPUT.PUT_LINE(p_msg);
  END IF;
END debug_print;

  /**
   * 引数に指定した非ASCII文字を含む文字列を、UTF8/BASE64でエンコードし
   * 80桁以内に収まるように折り返した複数行形式のデータに変換して返す.
   * 返されたRAW型はASCII文字だけを含んでおり、メールヘッダの値として使用できる.
   * 末尾に改行コードを付与するか指定することが可能.
   */
FUNCTION fn_make_header_value(
  p_value	IN  VARCHAR2,
  p_crlf	IN  BOOLEAN := TRUE
) RETURN RAW 
IS
  -- ヘッダ部のUTF-8/BASE64エンコード開始マーカー
  vc_encmark CONSTANT VARCHAR2(10) := '=?UTF-8?B?';

  -- ヘッダ部のエンコード終了マーカー
  vc_encmark_en CONSTANT VARCHAR2(2) := '?=';

  -- 変換結果 (32KiBが最大)
  v_ret RAW(32767);

BEGIN
  DECLARE
    -- エンコード後のヘッダ行を1行80byteに納めるための分割文字数
    -- UTF8なので日本語は3バイト程度に膨らむことを想定 (サロゲートペアは考慮外)
    -- BASE64なので1.333倍に膨らむことを想定
    vc_chunksize CONSTANT PLS_INTEGER := 12;

    -- 入力データ(p_value)の文字数
    vc_mxlen CONSTANT PLS_INTEGER := LENGTH(p_value);

    -- 現在処理中の桁      
    v_pos PLS_INTEGER := 1;

    -- 1行ごとに処理する対象文字列の切り出しバッファ
    v_linechunk VARCHAR2(24);

    -- BASE64エンコード処理用バッファ
    v_rowdata RAW(80);

  BEGIN
    LOOP
      -- すべて処理したらループ終了
      EXIT WHEN v_pos > vc_mxlen;

      -- 分割後であれば改行+タブ
      IF v_pos > 1 THEN
        v_ret := UTL_RAW.CONCAT(
                 v_ret, 
                 UTL_I18N.string_to_raw(c_crlf || c_tab, c_utf8)
                 );
      END IF; 

      -- 分割文字列の取得
      v_linechunk := SUBSTR(p_value, v_pos, vc_chunksize);

      -- UTF8に変換
      v_rowdata := UTL_I18N.string_to_raw(v_linechunk, c_utf8);
      IF v_rowdata IS NULL THEN
        raise_application_error(-20101, 'UTF8に変換できません。', FALSE);
      END IF; 

      -- 出力
      v_ret := UTL_RAW.CONCAT(
               v_ret, 
               UTL_I18N.string_to_raw(vc_encmark, c_utf8),
               UTL_ENCODE.base64_encode(v_rowdata),
               UTL_I18N.string_to_raw(vc_encmark_en, c_utf8)
             );

      -- 次の位置へ進む
      v_pos := v_pos + vc_chunksize;
    END LOOP; 

    IF p_crlf THEN
      -- 改行終端
      v_ret := UTL_RAW.CONCAT(
               v_ret, 
               UTL_I18N.string_to_raw(c_crlf, c_utf8)
             );
    END IF; 
  END;
  RETURN v_ret;
END fn_make_header_value;

  /**
   * 添付ファイルのファイル名のエンコードをRFC2231により行う.
   * 「filename*N*=xxxx」の形式の複数行となり、継続する場合は末尾はセミコロンとなる。
   * エンコードは文字コード名の識別子につづいて16進数でエンコードされた文字が続く.
   * (例) filename*0*=UTF-8''%E6%96%B0%E8%A6
   * http://www.asahi-net.or.jp/~BD9Y-KTU/htmlrel_f/dtd_f/rfc_f/rfc2231j.html
   * http://adiary.blog.abk.nu/0253
   * @param filename 添付ファイル名
   * @return UTF8の16進数表現でエンコードされたファイル名表現
   */
FUNCTION fn_make_attached_file_name(p_filename VARCHAR2) RETURN RAW AS
  v_buf RAW(32760);
  v_c RAW(1);

  v_pos PLS_INTEGER := 1;
  v_mxlen PLS_INTEGER;

  v_linebuf VARCHAR2(80) := 'UTF-8''''';
  TYPE t_lines IS TABLE OF VARCHAR2(80) INDEX BY binary_integer;
  v_lines t_lines;

BEGIN
  IF p_filename IS NULL THEN
    RETURN NULL;
  END IF;

  -- ファイル名をUTF8のバイナリに変換  
  v_buf := UTL_I18N.string_to_raw(p_filename, c_utf8);

  -- バイナリから「16進数」の文字列に変換。
  -- 54文字を超えた場合は次の行に折り返す.
  v_mxlen := UTL_RAW.length(v_buf);
  LOOP
    EXIT WHEN v_pos > v_mxlen;
    IF LENGTH(v_linebuf) > 54 THEN
      v_lines(v_lines.COUNT) := v_linebuf || ';';
      v_linebuf := NULL;
    END IF;
    v_c := utl_raw.substr(v_buf, v_pos, 1);
    v_linebuf := v_linebuf || '%' || rawtohex(v_c);
    v_pos := v_pos + 1;
  END LOOP;
  v_lines(v_lines.COUNT) := v_linebuf;

  -- ヘッダを構築してバイナリとして構築する.    
  v_buf := NULL;
  FOR idx IN v_lines.FIRST .. v_lines.LAST
  LOOP
    IF v_lines.COUNT > 1 THEN
      v_linebuf := c_tab || 'filename*' || idx || '*=' || v_lines(idx);
    ELSE
      v_linebuf := c_tab || 'filename*=' || v_lines(0);
    END IF;
    v_buf := UTL_RAW.CONCAT(
      v_buf,
      UTL_RAW.cast_to_raw(v_linebuf),
      UTL_RAW.cast_to_raw(c_crlf)
      );
  END LOOP;
  RETURN v_buf;
END fn_make_attached_file_name;

/**
 * 内部用.
 * From/Toなどのメールアドレスをもつヘッダを出力する。
 * @param p_header ヘッダ
 * @param p_to_list メールアドレスのリスト
 */
PROCEDURE pr_write_address(
  p_header VARCHAR2,
  p_address_list MAIL_ADDRESS_LIST
) AS
BEGIN
  -- ヘッダキー
  UTL_SMTP.write_raw_data(
    g_smtp_handle,
    UTL_RAW.CONCAT(
      UTL_RAW.cast_to_raw(p_header)
      )
    );

  -- メールアドレスの個数分繰り返す
  FOR idx IN p_address_list.FIRST .. p_address_list.LAST
  LOOP
    IF idx > 1 THEN
      UTL_SMTP.write_raw_data(
        g_smtp_handle,
        UTL_RAW.concat(
          UTL_I18N.string_to_raw(', '),
          UTL_RAW.cast_to_raw(c_crlf),
          UTL_RAW.cast_to_raw(c_tab)
          )
      );
    END IF;

    -- メールの表記が指定されていればUTF8+BASE64のMIMEヘッダエンコードで
    -- 出力する。(必要に応じて継続行にする。)
    DECLARE
      description	VARCHAR2(60) := p_address_list(idx).description;
      mailaddr		VARCHAR2(256) := p_address_list(idx).email;
      nameraw		RAW(32767);
      linelen		PLS_INTEGER;
    BEGIN

      IF description IS NOT NULL THEN
        -- エンコードしたアドレス表記を出力
        nameraw := fn_make_header_value(description, FALSE);
        UTL_SMTP.write_raw_data(
          g_smtp_handle,
          nameraw
        );
        -- アドレス部をつづけて出力できるか、継続行にするか判定
        linelen := UTL_RAW.LENGTH(nameraw) + length(mailaddr);
        IF linelen >= 70 THEN -- アドレス前後の山括弧とヘッダ名を含まず
          -- EMAILを出力するに桁数が足りない場合は継続行とする.
          UTL_SMTP.write_raw_data(
            g_smtp_handle,
            UTL_RAW.CONCAT(
              UTL_RAW.cast_to_raw(c_crlf),
              UTL_RAW.cast_to_raw(c_tab)
              )
          );
        ELSE
          -- つづけてアドレス出力可能
          UTL_SMTP.write_raw_data(
            g_smtp_handle,
            UTL_RAW.cast_to_raw(' ')
          );
        END IF;
      END IF;
    END;

    -- メールアドレスの出力。
    -- 前後には山括弧をつける。
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      UTL_RAW.CONCAT(
        UTL_I18N.string_to_raw('<'),
        UTL_I18N.string_to_raw(p_address_list(idx).EMAIL),
        UTL_I18N.string_to_raw('>')
        )
      );

  END LOOP;

  -- ヘッダ終端
  UTL_SMTP.write_raw_data(
    g_smtp_handle,
    UTL_RAW.cast_to_raw(c_crlf)
  );
END pr_write_address;

/**
 * 内部用.
 * UTL_SMTPメール送信でハンドルを取得、送信先と基本ヘッダの設定までを行う.
 * @param p_mailhost SMTPサーバのホスト
 * @param p_mailport SMTPサーバのボート
 * @param p_from 送信元メールアドレス
 * @para, p_to_list 送信先メールアドレスリスト
 * @para, p_cc_list CCメールアドレスリスト
 * @para, p_bcc_list BCCメールアドレスリスト
 * @param p_subject 件名
 */
PROCEDURE pr_open_mail(
  p_mailhost VARCHAR2,
  p_mailport NUMBER,
  p_from mail_address,
  p_to_list mail_address_list,
  p_cc_list mail_address_list,
  p_bcc_list mail_address_list,
  p_subject VARCHAR2
) AS
  p_from_list mail_address_list;
BEGIN
  p_from_list(1) := p_from;

  -- SMTPサーバへの接続
  g_smtp_handle := UTL_SMTP.open_connection(p_mailhost, p_mailport);
  BEGIN
    UTL_SMTP.helo(g_smtp_handle, c_mailhost);

    -- MAIL FROM
    UTL_SMTP.mail(g_smtp_handle, '<' || p_from.email || '>');

    -- RCPT TOを宛先ごとに繰り返す
    FOR idx IN p_to_list.FIRST .. p_to_list.LAST
    LOOP
      UTL_SMTP.rcpt(g_smtp_handle, '<' || p_to_list(idx).email || '>');
    END LOOP;

    -- メールデータ開始
    UTL_SMTP.open_data(g_smtp_handle);

    -- FROMヘッダ
    pr_write_address('From: ', p_from_list);

    -- TOヘッダ
    IF p_to_list.first IS NOT NULL THEN
      pr_write_address('To: ', p_to_list);
    END IF;

    -- CCヘッダ
    IF p_cc_list.first IS NOT NULL THEN
      pr_write_address('Cc: ', p_cc_list);
    END IF;

    -- BCCヘッダ
    IF p_bcc_list.first IS NOT NULL THEN
      pr_write_address('Bcc: ', p_bcc_list);
    END IF;

    -- 件名ヘッダ
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      UTL_RAW.cast_to_raw('Subject: ')
      );
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      fn_make_header_value(p_subject)
      );

  EXCEPTION WHEN OTHERS THEN
    BEGIN
      -- コネクションをクローズする.
      UTL_SMTP.quit(g_smtp_handle);
    EXCEPTION WHEN OTHERS THEN
      -- クローズの失敗は無視する.
      NULL;
    END;
    g_smtp_handle := NULL;
    RAISE;
  END;
END pr_open_mail;

/**
 * メールオープン後の状態において、メール送信を閉じる.
 */
PROCEDURE pr_quit_mail(p_abort IN BOOLEAN) IS
BEGIN
  IF g_smtp_handle.host IS NOT NULL THEN
    IF p_abort THEN
      BEGIN
        -- メールデータ破棄
        UTL_SMTP.rset(g_smtp_handle);
      EXCEPTION WHEN OTHERS THEN
        -- 破棄の失敗は無視する.
        NULL;
      END;
    ELSE
        -- メールデータ完了
        UTL_SMTP.close_data(g_smtp_handle); 
    END IF;

    BEGIN
      -- コネクションをクローズする.
      UTL_SMTP.quit(g_smtp_handle);
    EXCEPTION WHEN OTHERS THEN
      -- クローズの失敗は無視する.
      NULL;
    END;

    -- ハンドルをクリアする.
    g_smtp_handle := NULL;
  END IF;  
END pr_quit_mail;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : メール送信(添付ファイルなし)
  概要   : 添付ファイルなしのメールを送信する。
  名前   : pr_send_mail
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mailhost          : IN  SMTPサーバのホスト
    p_mailport          : IN  SMTPサーバのポート
    p_from              : IN  送信元メールアドレス
    p_to_list           : IN  送信先メールアドレスリスト
    p_cc_list           : IN  CCメールアドレスリスト
    p_bcc_list          : IN  BCCメールアドレスリスト
    p_subject           : IN  件名
    p_message           : IN  本文
*******************************************************************************/
PROCEDURE pr_send_mail(
  p_mailhost	IN  VARCHAR2,
  p_mailport	IN  NUMBER,
  p_from	IN  mail_address,
  p_to_list	IN  mail_address_list,
  p_cc_list	IN  mail_address_list,
  p_bcc_list	IN  mail_address_list,
  p_subject	IN  VARCHAR2,
  p_message	IN  VARCHAR2)
IS
BEGIN
  pr_open_mail(p_mailhost, p_mailport, p_from, p_to_list, p_cc_list, p_bcc_list, p_subject);
  BEGIN
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      UTL_RAW.concat(
        UTL_RAW.cast_to_raw('MIME-version: 1.0'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw('Content-type: text/plain; '),
        UTL_RAW.cast_to_raw('charset=UTF-8'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw('Content-transfer-encoding: BASE64'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_ENCODE.base64_encode(
          UTL_I18N.string_to_raw(p_message, c_utf8)
          )
        )
      );

    pr_quit_mail(p_abort => false);

    EXCEPTION WHEN OTHERS THEN
      pr_quit_mail(p_abort => true);
      RAISE_APPLICATION_ERROR(-20120, 'メール送信に失敗しました。' || SQLERRM, TRUE);
  END;
END pr_send_mail;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 添付ファイルありメール送信
  概要   : 添付ファイル(複数指定可能)付きのメールを送信する。
  名前   : pr_send_mail_with_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mailhost          : IN  SMTPサーバのホスト
    p_mailport          : IN  SMTPサーバのポート
    p_from              : IN  送信元メールアドレス
    p_to_list           : IN  送信先メールアドレスリスト
    p_cc_list           : IN  CCメールアドレスリスト
    p_bcc_list          : IN  BCCメールアドレスリスト
    p_subject           : IN  件名
    p_message           : IN  本文
    p_files             : IN  添付ファイル情報のリスト、空の場合は添付なし
*******************************************************************************/
PROCEDURE pr_send_mail_with_file(
  p_mailhost	IN  VARCHAR2,
  p_mailport	IN  NUMBER,
  p_from	IN  mail_address,
  p_to_list	IN  mail_address_list,
  p_cc_list	IN  mail_address_list,
  p_bcc_list	IN  mail_address_list,
  p_subject	IN  VARCHAR2,
  p_message	IN  VARCHAR2,
  p_files	IN  attached_files)
IS
  c_separator	CONSTANT VARCHAR2(50) := '----_' || DBMS_RANDOM.string('A', 45);
BEGIN
  IF p_files.FIRST IS NULL THEN
    -- 添付ファイルなしの場合
    pr_send_mail(p_mailhost, p_mailport, p_from, p_to_list, p_cc_list, p_bcc_list, p_subject, p_message);
    RETURN;
  END IF;

  pr_open_mail(p_mailhost, p_mailport, p_from, p_to_list, p_cc_list, p_bcc_list, p_subject);
  BEGIN
    -- ヘッダー部の作成(MIME)
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      UTL_RAW.concat(
        UTL_RAW.cast_to_raw('MIME-version: 1.0'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw('Content-type: multipart/mixed;'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw(' boundary=' || c_separator),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw(c_crlf)
        )
      );

    -- 本文の作成
    UTL_SMTP.write_raw_data(
      g_smtp_handle,
      UTL_RAW.concat(
        UTL_RAW.cast_to_raw('--' || c_separator),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw('Content-type: text/plain;'),
        UTL_RAW.cast_to_raw('Charset=UTF-8: text/plain;'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw('Content-transfer-encoding: BASE64'),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_RAW.cast_to_raw(c_crlf),
        UTL_ENCODE.base64_encode(
          UTL_I18N.string_to_raw(p_message, c_utf8)
          ),
        UTL_RAW.cast_to_raw(c_crlf)
        )
      );

    -- 全ての添付ファイルを出力する
    FOR idx IN p_files.FIRST .. p_files.LAST
    LOOP
      DECLARE
        -- 対象添付ファイル
        p_file attached_file := p_files(idx);
      BEGIN
        -- 添付ファイル開始
        UTL_SMTP.write_raw_data(
          g_smtp_handle,
          UTL_RAW.concat(
            UTL_RAW.cast_to_raw('--' || c_separator),
            UTL_RAW.cast_to_raw(c_crlf),

            -- 添付ファイルのコンテンツタイプ
            UTL_RAW.cast_to_raw('Content-Type: '
                || p_file.content_type || ';' || c_crlf || c_tab || 'name="'),

            -- MIMEによるファイル名の指定 (Outlookなどは、こちらで認識する。)
            fn_make_header_value(p_file.file_name, FALSE),
            UTL_RAW.cast_to_raw('"' || c_crlf),

            -- 添付ファイルのファイル名
            -- Thunderbirdなどは、こちらで認識する。
            UTL_RAW.cast_to_raw('Content-Disposition: attachment;'),
            UTL_RAW.cast_to_raw(c_crlf),
            fn_make_header_value(p_file.file_name),

            -- 添付ファイルデータはBASE64によるエンコードされていることを示す。
            UTL_RAW.cast_to_raw('Content-transfer-encoding: BASE64'),
            UTL_RAW.cast_to_raw(c_crlf),
            -- MIMEヘッダ終了
            UTL_RAW.cast_to_raw(c_crlf)
            )
          );

        -- 添付ファイル出力
        DECLARE
          amount BINARY_INTEGER := 768; -- 48の倍数(3と4で割り切れる数, 48バイト=64桁);
          pos pls_integer := 1;
          blob_len pls_integer := DBMS_LOB.getlength(p_file.content);
          buf raw(1152); -- BASE64変換後のサイズ(余裕を見て読み込みバイトの1.5倍を確保)
        BEGIN
          WHILE pos < blob_len
          LOOP
            DBMS_LOB.read(p_file.content, amount, pos, buf);
            UTL_SMTP.write_raw_data(
              g_smtp_handle,
              UTL_ENCODE.base64_encode(buf)
              );
            buf := NULL;
            pos := pos + amount;
          END LOOP;
        END;
      END;

      -- 添付ファイル終端
      UTL_SMTP.write_raw_data(
        g_smtp_handle,
        UTL_RAW.concat(
          UTL_RAW.cast_to_raw(c_crlf)
          )
        );
    END LOOP;

    -- MIME終端
    UTL_SMTP.WRITE_RAW_DATA(
      g_smtp_handle,
      UTL_RAW.concat(
        UTL_RAW.cast_to_raw('--' || c_separator || '--'),
        UTL_RAW.cast_to_raw(c_crlf)
        )
      );

    pr_quit_mail(p_abort => false);

    EXCEPTION WHEN OTHERS THEN
      pr_quit_mail(p_abort => true);
      RAISE_APPLICATION_ERROR(-20120, 'メール送信に失敗しました。' || SQLERRM, TRUE);
  END;
END pr_send_mail_with_file;

END C_X9111Q;
/
