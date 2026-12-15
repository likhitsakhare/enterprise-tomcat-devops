package com.lab.employee;

import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.*;

@WebServlet(urlPatterns = {"/health/live", "/health/ready"})
public class HealthServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request,
                         HttpServletResponse response)
            throws IOException {

        response.setContentType("application/json");
        response.setHeader("Cache-Control", "no-store");

        if ("/health/live".equals(request.getServletPath())) {

            response.setStatus(200);

            response.getWriter().write(
                "{\"status\":\"UP\",\"application\":\"UP\"}"
            );

            return;
        }

        try (Connection connection = Database.getConnection();
             PreparedStatement statement =
                 connection.prepareStatement("SELECT 1");
             ResultSet result = statement.executeQuery()) {

            response.setStatus(200);

            response.getWriter().write(
                "{\"status\":\"UP\",\"database\":\"UP\"}"
            );

        } catch (Exception exception) {

            getServletContext().log(
                "Readiness check failed", exception
            );

            response.setStatus(503);

            response.getWriter().write(
                "{\"status\":\"DOWN\",\"database\":\"DOWN\"}"
            );
        }
    }
}
