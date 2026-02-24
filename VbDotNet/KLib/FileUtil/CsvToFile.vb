Namespace FileUtil

    ''' <summary>
    ''' 内部情報をＣＳＶファイルとして出力する
    ''' </summary>
    ''' <remarks></remarks>
    Public Class CsvToFile

#Region "変数"

        'ファイル名
        Private csvFileName As String = String.Empty
        'エンコード
        Private encoding As String = KConst.Encode.SHIFT
        Private en As System.Text.Encoding

        'ＣＳＶデータテーブル
        Private _csvDt As DataTable

        'ＣＳＶヘッダー(配列)
        Private _csvHead() As String

        'ヘッダーを付けるかどうか
        Private _IsHeaer As Boolean = True
        WriteOnly Property IsHeader() As Boolean
            Set(ByVal value As Boolean)
                _IsHeaer = value
            End Set
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal dt As DataTable, ByVal file As String, ByVal en As String)

            Try
                '初期化・代入
                _csvDt = dt
                csvFileName = file
                encoding = en

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

#End Region

        ''' <summary>
        ''' 出力処理
        ''' </summary>
        ''' <remarks></remarks>
        Public Sub OutputRun()

            Try
                'ファイル出力
                OutputToFile()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        Private Sub OutputToFile()

            'CSVファイルに書き込むときに使うEncoding
            Dim enc As System.Text.Encoding = System.Text.Encoding.GetEncoding(encoding)

            '開く
            Dim sr As New System.IO.StreamWriter(csvFileName, False, enc)

            Dim colCount As Integer = _csvDt.Columns.Count
            Dim lastColIndex As Integer = colCount - 1

            If _IsHeaer Then

                'ヘッダを書き込む
                For i As Integer = 0 To colCount - 1
                    'ヘッダの取得
                    Dim field As String = _csvDt.Columns(i).Caption
                    '"で囲む必要があるか調べる
                    If field.IndexOf(ControlChars.Quote) > -1 OrElse _
                        field.IndexOf(","c) > -1 OrElse _
                        field.IndexOf(ControlChars.Cr) > -1 OrElse _
                        field.IndexOf(ControlChars.Lf) > -1 OrElse _
                        field.StartsWith(" ") OrElse _
                        field.StartsWith(ControlChars.Tab) OrElse _
                        field.EndsWith(" ") OrElse _
                        field.EndsWith(ControlChars.Tab) Then
                        If field.IndexOf(ControlChars.Quote) > -1 Then
                            '"を""とする
                            field = field.Replace("""", """""")
                        End If
                        field = """" + field + """"
                    End If
                    'フィールドを書き込む
                    sr.Write(field)
                    'カンマを書き込む
                    If lastColIndex > i Then
                        sr.Write(","c)
                    End If
                Next i
                '改行する
                sr.Write(ControlChars.Cr + ControlChars.Lf)

            End If

            'レコードを書き込む
            Dim row As DataRow
            For Each row In _csvDt.Rows
                For i As Integer = 0 To colCount - 1
                    'フィールドの取得
                    Dim field As String = row(i).ToString()
                    '"で囲む必要があるか調べる
                    If field.IndexOf(ControlChars.Quote) > -1 OrElse _
                        field.IndexOf(","c) > -1 OrElse _
                        field.IndexOf(ControlChars.Cr) > -1 OrElse _
                        field.IndexOf(ControlChars.Lf) > -1 OrElse _
                        field.StartsWith(" ") OrElse _
                        field.StartsWith(ControlChars.Tab) OrElse _
                        field.EndsWith(" ") OrElse _
                        field.EndsWith(ControlChars.Tab) Then
                        If field.IndexOf(ControlChars.Quote) > -1 Then
                            '"を""とする
                            field = field.Replace("""", """""")
                        End If
                        field = """" + field + """"
                    End If
                    'フィールドを書き込む
                    sr.Write(field)
                    'カンマを書き込む
                    If lastColIndex > i Then
                        sr.Write(","c)
                    End If
                Next i
                '改行する
                sr.Write(ControlChars.Cr + ControlChars.Lf)
            Next row

            '閉じる
            sr.Close()

        End Sub

    End Class

#Region "例外クラス"

    Public Class CsvArgumentException
        Inherits ApplicationException

        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub

    End Class

#End Region

End Namespace
