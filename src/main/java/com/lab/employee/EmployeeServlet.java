package com.lab.employee;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.*;
import java.util.*;

@WebServlet("/employees")
public class EmployeeServlet extends HttpServlet {

    private void preventCaching(HttpServletResponse response) {
        response.setHeader("Cache-Control", "no-store");
    }

    @Override
    protected void doGet(HttpServletRequest request,
                         HttpServletResponse response)
            throws ServletException, IOException {

        preventCaching(response);

        List<Map<String, Object>> employees =
            new ArrayList<>();

        String sql = "SELECT id, name, email, department, "
                   + "designation FROM employees ORDER BY id";

        try (Connection connection = Database.getConnection();
             PreparedStatement statement =
                 connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {

            while (result.next()) {

                Map<String, Object> employee =
                    new LinkedHashMap<>();

                employee.put("id", result.getInt("id"));
                employee.put("name", result.getString("name"));
                employee.put("email", result.getString("email"));
                employee.put("department",
                    result.getString("department"));
                employee.put("designation",
                    result.getString("designation"));

                employees.add(employee);
            }

            request.setAttribute("employees", employees);

            request.getRequestDispatcher(
                "/WEB-INF/employees.jsp"
            ).forward(request, response);

        } catch (Exception exception) {

            getServletContext().log(
                "Failed to retrieve employees", exception
            );

            response.sendError(500,
                "Unable to retrieve employee records");
        }
    }

    @Override
    protected void doPost(HttpServletRequest request,
                          HttpServletResponse response)
            throws IOException {

        preventCaching(response);
        request.setCharacterEncoding("UTF-8");

        String action = request.getParameter("action");
        String sql;

        if ("add".equals(action)) {
            sql = "INSERT INTO employees "
                + "(name,email,department,designation) "
                + "VALUES (?,?,?,?)";

        } else if ("update".equals(action)) {
            sql = "UPDATE employees SET name=?, email=?, "
                + "department=?, designation=? WHERE id=?";

        } else if ("delete".equals(action)) {
            sql = "DELETE FROM employees WHERE id=?";

        } else {
            response.sendError(400, "Invalid operation");
            return;
        }

        try (Connection connection = Database.getConnection();
             PreparedStatement statement =
                 connection.prepareStatement(sql)) {

            if ("delete".equals(action)) {

                statement.setInt(1, Integer.parseInt(
                    request.getParameter("id")));

            } else {

                statement.setString(1,
                    request.getParameter("name"));

                statement.setString(2,
                    request.getParameter("email"));

                statement.setString(3,
                    request.getParameter("department"));

                statement.setString(4,
                    request.getParameter("designation"));

                if ("update".equals(action)) {
                    statement.setInt(5, Integer.parseInt(
                        request.getParameter("id")));
                }
            }

            int rows = statement.executeUpdate();

            getServletContext().log(
                "Employee operation=" + action
                + ", affectedRows=" + rows
            );

            response.sendRedirect(
                request.getContextPath() + "/employees"
            );

        } catch (NumberFormatException exception) {

            response.sendError(400, "Invalid employee ID");

        } catch (SQLIntegrityConstraintViolationException exception) {

            getServletContext().log(
                "Employee data constraint violation", exception
            );

            response.sendError(409,
                "Duplicate email or invalid employee data");

        } catch (Exception exception) {

            getServletContext().log(
                "Employee operation failed", exception
            );

            response.sendError(500,
                "Database operation failed");
        }
    }
}
