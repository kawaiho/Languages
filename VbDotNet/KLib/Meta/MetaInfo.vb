Namespace Meta

    ''' <summary>
    ''' アセンブリ情報に関するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class MetaInfo

        ''' <summary>
        ''' アセンブリの
        ''' </summary>
        ''' <param name="ver"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetAssemblyDate(ByVal ver As System.Diagnostics.FileVersionInfo) As Date

            Try
                'Dim ver As System.Diagnostics.FileVersionInfo = _
                '    System.Diagnostics.FileVersionInfo.GetVersionInfo( _
                '    System.Reflection.Assembly.GetExecutingAssembly().Location)
                Dim dtUpdate As DateTime = System.IO.File.GetLastWriteTime(ver.FileName)

                Return dtUpdate

            Catch ex As Exception
                Throw ex
            End Try

        End Function

    End Class

End Namespace
