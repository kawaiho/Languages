Public NotInheritable Class Validation

#Region "　IsNumeric メソッド (+1)　"

    Public Overloads Shared Function IsNumeric(ByVal stTarget As String) As Boolean
        Return Double.TryParse( _
            stTarget, _
            System.Globalization.NumberStyles.Any, _
            Nothing, _
            0.0# _
        )
    End Function

    Public Overloads Shared Function IsNumeric(ByVal oTarget As Object) As Boolean
        Return IsNumeric(oTarget.ToString())
    End Function

#End Region

End Class
