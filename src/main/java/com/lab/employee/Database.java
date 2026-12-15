package com.lab.employee;

import java.sql.Connection;
import java.sql.SQLException;
import javax.naming.InitialContext;
import javax.naming.NamingException;
import javax.sql.DataSource;

public class Database {

    public static Connection getConnection()
            throws SQLException, NamingException {

        DataSource dataSource = (DataSource)
            new InitialContext().lookup(
                "java:comp/env/jdbc/EmployeeDB"
            );

        return dataSource.getConnection();
    }
}
