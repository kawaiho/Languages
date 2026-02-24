Namespace FileUtil

    Public Class ImportErrorItem

        Private _RowNo As Integer
        Private _ColumnInfo As ImportColumn
        Private _IsEssentialError As Boolean
        Private _IsTypeError As Boolean
        Private _IsByteLengthError As Boolean
        'Private _ErrorMessage As String

        Enum ErrroKB
            EssentialError '必須エラー
            TypeError '型エラー
            ByteLengthError '長さエラー
        End Enum

        ''' <summary>
        ''' エラー行ナンバー
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property RowNo As Integer
            Set(ByVal value As Integer)
                _RowNo = value
            End Set
            Get
                Return _RowNo
            End Get
        End Property

        ''' <summary>
        ''' エラー列情報
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property ColumnInfo As ImportColumn
            Set(ByVal value As ImportColumn)
                _ColumnInfo = value
            End Set
            Get
                Return _ColumnInfo
            End Get
        End Property

        ''' <summary>
        ''' 必須指定で未入力ならエラー
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Property IsEssentialError() As Boolean
            Get
                Return _IsEssentialError
            End Get
            Set(ByVal value As Boolean)
                _IsEssentialError = value
            End Set
        End Property

        ''' <summary>
        ''' 指定の型でない場合エラー
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Property IsTypeError() As Boolean
            Get
                Return _IsTypeError
            End Get
            Set(ByVal value As Boolean)
                _IsTypeError = value
            End Set
        End Property

        ''' <summary>
        ''' 指定のバイト数を超える場合エラー
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Property IsByteLengthError() As Boolean
            Get
                Return _IsByteLengthError
            End Get
            Set(ByVal value As Boolean)
                _IsByteLengthError = value
            End Set
        End Property

        ''' <summary>
        ''' エラーアイテムをセットします。
        ''' </summary>
        ''' <param name="item"></param>
        ''' <param name="r">行№</param>
        ''' <param name="c">列アイテム</param>
        ''' <param name="kb"></param>
        ''' <remarks></remarks>
        Public Shared Sub SetErrorItem(ByRef item As ImportErrorItem, ByVal r As Integer, ByVal c As ImportColumn, ByVal kb As ErrroKB)

            If item Is Nothing Then
                item = New ImportErrorItem
                item.RowNo = r
                item.ColumnInfo = c
            End If

            Select Case kb
                Case ErrroKB.EssentialError
                    item.IsEssentialError = True
                Case ErrroKB.TypeError
                    item.IsTypeError = True
                Case ErrroKB.ByteLengthError
                    item.IsByteLengthError = True
            End Select

        End Sub

    End Class

End Namespace
