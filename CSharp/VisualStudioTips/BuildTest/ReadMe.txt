１．ビルド後イベントのコマンドライン
⇒xcopy $(ProjectDir)bin $(SolutionDir)bin /E/Y
※ビルド後のbinフォルダ以下がすべてコピーされる
※ソリューションディレクトリの直下にbinフォルダはあらかじめ作成しておく
