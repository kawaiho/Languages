Namespace FileUtil

    ''' <summary>
    ''' フォームのポジションに関するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class FormPosition

        Private _SaveFileName As String

        Public Sub New()
            _SaveFileName = ""
        End Sub

        ''' <summary>
        ''' フォームポジションを保存するファイル名
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Property SaveFileName() As String
            Get
                Return _SaveFileName
            End Get

            Set(ByVal value As String)
                _SaveFileName = value
            End Set
        End Property

        ''' <summary>
        ''' フォームロード時のファイル読み込み処理
        ''' </summary>
        ''' <param name="f">フォームオブジェクト</param>
        ''' <remarks></remarks>
        Public Sub ReadFile(ByVal f As Form)

            'ファイル指定がなければ、ファイル名を"フォーム名.txt"とする
            If _SaveFileName.Equals("") Then
                _SaveFileName = f.Name & ".txt"
            End If

            'ファイルが存在しないなら
            If Not System.IO.File.Exists(_SaveFileName) Then

                'フォルダの作成（作成済みであっても問題なし）
                Dim dir As String = System.IO.Path.GetDirectoryName(_SaveFileName)

                If Not dir.Equals("") Then
                    System.IO.Directory.CreateDirectory(dir)
                End If

                Exit Sub

            End If

            '前回の閉じたときのフォームの位置情報を読み込む
            Try
                Dim Reader As New IO.StreamReader(_SaveFileName)
                f.Left = Convert.ToInt16(Reader.ReadLine)
                f.Top = Convert.ToInt16(Reader.ReadLine)
                f.Width = Convert.ToInt16(Reader.ReadLine)
                f.Height = Convert.ToInt16(Reader.ReadLine)
                Reader.Close()

            Catch ex As Exception
                '深刻なエラーではない為、例外のスローはしない
                Console.WriteLine(ex.Message)
            End Try

        End Sub

        ''' <summary>
        ''' フォームクローズ時のファイル保存処理
        ''' </summary>
        ''' <param name="f">フォームオブジェクト</param>
        ''' <remarks></remarks>
        Public Sub SaveFile(ByVal f As Form)

            'ファイル指定がなければ、ファイル名を"フォーム名.txt"とする
            If _SaveFileName.Equals("") Then
                _SaveFileName = f.Name & ".txt"
            End If

            'ファイルの存在有無に関わらず、上書き保存する
            Try
                'フォームの位置情報を保存しておく
                Dim Writer As New IO.StreamWriter(_SaveFileName)

                Writer.WriteLine(f.Left)
                Writer.WriteLine(f.Top)
                Writer.WriteLine(f.Width)
                Writer.WriteLine(f.Height)
                Writer.Close()

            Catch ex As Exception
                '深刻なエラーではない為、例外のスローはしない
                Console.WriteLine(ex.Message)
            End Try

        End Sub

    End Class

End Namespace
