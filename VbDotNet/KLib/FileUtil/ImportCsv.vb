Namespace FileUtil

    Public Class ImportCsv

#Region "変数・プロパティ"

        Private _FileName As String = String.Empty
        Private _BeginRowNo As Integer = 2

        Private _IsContinueToCheck As Boolean = True
        Private _IsHeader As Boolean = True
        Private _Encoding As String = KConst.Encode.SHIFT

        Private _Data As DataTable

        ''' <summary>
        ''' エンコーディング
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>KConst.Encodeより取得する</remarks>
        Property Encoding As String
            Set(ByVal value As String)
                _Encoding = value
            End Set
            Get
                Return _Encoding
            End Get
        End Property

        ''' <summary>
        ''' 先頭行をヘッダー扱いするかどうか
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property IsHeader As Boolean
            Set(ByVal value As Boolean)
                _IsHeader = value
            End Set
            Get
                Return _IsHeader
            End Get
        End Property

        ''' <summary>
        ''' 読み込み対象Csvファイル名（フルパス）
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        ReadOnly Property FileName() As String
            Get
                Return _FileName
            End Get
        End Property

        ''' <summary>
        ''' 読み込まれたデータ格納用データテーブル
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        ReadOnly Property Data As DataTable
            Get
                Return _Data
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        ''' <summary>
        ''' コンストラクタ
        ''' </summary>
        ''' <param name="fileNM">読み込み対象Excelファイル名（フルパス）</param>
        ''' <remarks></remarks>
        Public Sub New(ByVal fileNM As String)
            _FileName = fileNM
        End Sub

#End Region

        ''' <summary>
        ''' 読み込み処理をする
        ''' </summary>
        ''' <remarks></remarks>
        Public Sub ReadCSV()

            '----------------------------------------
            ' チェック
            '----------------------------------------
            'ファイルがあるか調べる
            If Not System.IO.File.Exists(_FileName) Then
                Throw New ImportExcelException(_FileName & "は存在しません。")
            End If

            '----------------------------------------
            ' 読み込み
            '----------------------------------------
            Dim tfp As New Microsoft.VisualBasic.FileIO.TextFieldParser(_FileName, System.Text.Encoding.GetEncoding(_Encoding))
            tfp.TextFieldType = Microsoft.VisualBasic.FileIO.FieldType.Delimited 'デフォルトでDelimitedなので、必要なし
            tfp.Delimiters = New String() {","} '区切り文字を,とする
            tfp.HasFieldsEnclosedInQuotes = True 'フィールドを"で囲み、改行文字、区切り文字を含めることができるか
            tfp.TrimWhiteSpace = True 'フィールドの前後からスペースを削除する

            Dim row As DataRow
            Dim r As Integer
            _Data = New DataTable

            '行数分ループ
            While Not tfp.EndOfData

                'フィールドを読み込む
                Dim fields As String() = tfp.ReadFields()

                If _IsHeader AndAlso tfp.LineNumber = 2 Then 'なぜか2が先頭行になっている
                    '先頭行はヘッダー
                    For i As Integer = 0 To fields.Length - 1
                        _Data.Columns.Add(fields(i))
                    Next
                Else
                    '2行目以降はデータ
                    row = _Data.NewRow

                    For i As Integer = 0 To fields.Length - 1
                        row.Item(i) = fields(i)
                    Next

                    _Data.Rows.Add(row)
                End If

                r += 1
            End While

            '----------------------------------------
            ' 後始末
            '----------------------------------------
            tfp.Close()

        End Sub

    End Class

    Public Class ImportCsvException
        Inherits ApplicationException

        Public Sub New(ByVal Message As String)
            MyBase.New(Message)
        End Sub

    End Class

End Namespace
