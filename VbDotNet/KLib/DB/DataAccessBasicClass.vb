Namespace DB

    Public Class DataAccessBasicClass

#Region "変数・プロパティ"

        'データベースアクセスクラス
        Private _db As DB.SQLSeverUtil
        Public Property db() As DB.SQLSeverUtil
            Set(ByVal value As DB.SQLSeverUtil)
                _db = value
            End Set
            Get
                Return _db
            End Get
        End Property

        '文字列型ＳＱＬ文
        Private _strSQL As String = String.Empty
        Public Property strSQL() As String
            Set(ByVal value As String)
                _strSQL = value
            End Set
            Get
                '本来は "Return _strSQL" だけでよいが、
                'サブクラスで "strSQL = String.Format(sbSQL.ToString())" をコーディングしていない場合
                'strSQLは "" になってしまうので、このようにしている
                If _strSQL.Equals("") Then
                    Return _sbSQL.ToString
                Else
                    Return _strSQL
                End If
            End Get
        End Property

        'ストリングビルダー型ＳＱＬ文
        Private _sbSQL As StringBuilder
        Public Property sbSQL() As StringBuilder
            Set(ByVal value As StringBuilder)
                _sbSQL = value
            End Set
            Get
                Return _sbSQL
            End Get
        End Property

        'データテーブル
        Private _dt As DataTable
        Public Property dt() As DataTable
            Set(ByVal value As DataTable)
                _dt = value
            End Set
            Get
                Return _dt
            End Get
        End Property

        '更新件数
        Private _UpdateCount As Integer
        Public Property UpdateCount() As Integer
            Set(ByVal value As Integer)
                _UpdateCount = value
            End Set
            Get
                Return _UpdateCount
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal db As DB.SQLSeverUtil)

            'DBアクセスクラス
            _db = db

            'インスタンスの作成
            _sbSQL = New StringBuilder

        End Sub

#End Region

    End Class

End Namespace
