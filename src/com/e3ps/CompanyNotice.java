package com.e3ps;

import java.sql.Timestamp;

import com.ptc.windchill.annotations.metadata.ColumnProperties;
import com.ptc.windchill.annotations.metadata.ColumnType;
import com.ptc.windchill.annotations.metadata.GenAsPersistable;
import com.ptc.windchill.annotations.metadata.GeneratedProperty;
import com.ptc.windchill.annotations.metadata.PropertyConstraints;

import wt.fc.WTObject;
import wt.util.WTException;

/**
 * 사내 공지사항.
 */
@GenAsPersistable(
        superClass = WTObject.class,
        properties = {
                @GeneratedProperty(name = "title", type = String.class, javaDoc = "제목",
                        constraints = @PropertyConstraints(required = true, upperLimit = 200)),
                @GeneratedProperty(name = "content", type = String.class, javaDoc = "내용",
                        constraints = @PropertyConstraints(required = true),
                        columnProperties = @ColumnProperties(columnType = ColumnType.CLOB)),
                @GeneratedProperty(name = "viewUntil", type = Timestamp.class,
                        javaDoc = "열람기한. 값이 없으면 기한 없이 열람할 수 있다.")
        })
public class CompanyNotice extends _CompanyNotice {

    static final long serialVersionUID = 1L;

    public static CompanyNotice newCompanyNotice() throws WTException {
        final CompanyNotice instance = new CompanyNotice();
        instance.initialize();
        return instance;
    }
}
