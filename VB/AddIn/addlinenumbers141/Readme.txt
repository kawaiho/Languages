-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
                             AddLineNumbers VB6/VBA
                                  Version 1.41
-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

          本ソフトはVB6及びOfficeVBA環境のVisualBasicEditor用の
        アドインです。
          以下の環境のコードウィンドウに行番号を追加します。

          ・VisualBasic 6.0
          ・Office2000,XP,2003,2007,2010(32bit) の VisualBasicEditor
          ・Expression1,2 の VisualBasicEditor

          64bit用Officeにて利用するはAddLineNumbers VBA for x64を
        使用してください。
          Windows9x,NT4.0環境での利用はVersion1.31を使用してください。

◆配布ファイル構成

  addlinenumbers141.zip には以下のファイルが格納されています。

        Readme.txt                       このファイル
        VB6IDEAddLineNumbersAddin.dll    アドイン本体ファイル

◆動作環境

    Windows2000,XP,Vista,7以上
    VisualBasic6.0及びOffice2000,XP,2003,2007,2010(32bit)及びExpression1/2

    Office2010はOffice2010 Betaにて動作確認をしています。

◆インストール方法

  VB6IDEAddLineNumbersAddin.dll を適当なフォルダに展開後、
  コマンドプロンプト/DOSプロンプトにて
    regsvr32 <展開したフォルダ>\VB6IDEAddLineNumbersAddin.dll
  として登録を行います。
  WindowsVista以降でのregsvr32実行には管理者権限が必要です。

◆アンインストール方法

  コマンドプロンプト/DOSプロンプトにて
    regsvr32 <展開したフォルダ>\VB6IDEAddLineNumbersAddin.dll /u
  として登録解除を行います。
  その後、VB6IDEAddLineNumbersAddin.dll を手動で削除します。
  WindowsVista以降でのregsvr32実行には管理者権限が必要です。

◆作成環境

    VisualStudio 2008 Professional(VisualC++ 2008) + ServicePack1
    WindowsXP Professional + ServicePack3

◆著作権

    AddLineNumbers VB6/VBA及びAddLineNumbers VBAの著作権は、
  MTJ-Kが有します。

◆注意

    本ソフトウェアの不具合により生じた如何なる事態にも作者は責任を
  負いません。

◆連絡先

    バグや要望、その他に何かありましたら下記のメールアドレスにお願いします。

    電子メール宛先：mtj-k@nifty.com
    ホームページ  ：http://homepage1.nifty.com/mtj-k/

◆バージョン履歴
2008/06/17      Version 1.00
    ・初版公開

2008/06/23      Version 1.01
    ・コードウィンドウを複数立ち上げている場合のパフォーマンスを改善
    ・VB6.0において関連付けにより起動した場合にコードウィンドウの初回表示が
      おかしくなることがあった不具合を修正

2008/07/06      Version 1.10
    ・VB6.0デバッグ実行時の行番号表示に対応

2008/07/08      Version 1.11
    ・VB6.0デバッグ実行時においてコードウィンドウの挙動がおかしくなる不具合
      を修正
    ・VB6.0デバッグ実行時において読み取り専用であるファイルの行番号が表示さ
      れなかった不具合を修正

2008/10/26      Version 1.20
    ・プロシージャ別で表示している場合に宣言セクションの行末判定が間違って
      いた不具合を修正
    ・Expression 2においてエラーが発生していた問題に対応

2009/06/14      Version 1.30
    ・文字セットがANSIであるフォントが取り扱えなかった不具合を修正
    ・Windowsの[ウィンドウの境界]設定が1より大きい場合に行番号幅が必要以上に
      広くなる不具合を修正
    ・行番号幅がより適切な幅となるよう計算方法を改善
    ・斜体フォントにおいて文字欠けが発生しないよう描画処理を改善
    ・半角スペースが数値よりもフォント幅が狭い場合も右寄せで描画するよう改善
    ・フォントの生成/破棄を効率化
    ・行番号幅の取得処理を効率化
    ・存在しないフォントが指定された場合の挙動を修正
    ・VBEロケール情報の取得方法を変更
    ・フォント変更後に行番号領域の描画が乱れに対する対策を実施

2009/11/23      Version 1.40
    ・開発環境をVisual C++ 2008に変更
      (上記よりWindows9x及びNT4.0のサポートを終了)
    ・Windows9xサポート終了に伴いUNICODEコンパイルに変更
    ・Office2010 Betaに対応
    ・名称をAddLineNumbers for VB6/VBE6からAddLineNumbers VB6/VBAに変更
    ・64bit版とのソース互換

2009/12/18      Version 1.41
    ・プロシージャ別表示において行末が不正となることがある不具合を修正
    ・クラスモジュールのプロシージャ別表示において行番号が表示されないことが
      ある不具合を修正
