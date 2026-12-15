<%@ page contentType="text/html;charset=UTF-8" %>
<%@ page import="java.util.*" %>

<%!
    private String escape(Object value) {
        return String.valueOf(value)
            .replace("&", "&amp;")
            .replace("<", "&lt;")
            .replace(">", "&gt;")
            .replace("\"", "&quot;")
            .replace("'", "&#39;");
    }
%>

<!DOCTYPE html>
<html>
<head>
    <title>Employee Management System</title>

    <link rel="stylesheet"
          href="<%= request.getContextPath() %>/css/style.css">
</head>

<body>

<header>
    <h1>Employee Management System</h1>
    <p>Cloud and DevOps Administration Lab | v1.0.0</p>
</header>

<main>

    <section>
        <h2>Add Employee</h2>

        <form method="post">
            <input type="hidden" name="action" value="add">

            <input name="name" placeholder="Full name"
                   maxlength="100" required>

            <input type="email" name="email"
                   placeholder="Email" maxlength="150" required>

            <input name="department" placeholder="Department"
                   maxlength="100" required>

            <input name="designation" placeholder="Designation"
                   maxlength="100" required>

            <button type="submit">Add Employee</button>
        </form>
    </section>

    <section>

        <h2>Employee Records</h2>

        <%
            List<Map<String, Object>> employees =
                (List<Map<String, Object>>)
                request.getAttribute("employees");
        %>

        <p>Total employees: <%= employees.size() %></p>

        <div class="table-wrapper">

        <table>
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Name</th>
                    <th>Email</th>
                    <th>Department</th>
                    <th>Designation</th>
                    <th>Actions</th>
                </tr>
            </thead>

            <tbody>

            <% for (Map<String, Object> employee : employees) {
                String id = escape(employee.get("id"));
            %>

            <tr>

                <td><%= id %></td>

                <td>
                    <input form="edit-<%= id %>"
                           name="name"
                           value="<%= escape(employee.get("name")) %>"
                           maxlength="100" required>
                </td>

                <td>
                    <input form="edit-<%= id %>"
                           type="email" name="email"
                           value="<%= escape(employee.get("email")) %>"
                           maxlength="150" required>
                </td>

                <td>
                    <input form="edit-<%= id %>"
                           name="department"
                           value="<%= escape(employee.get("department")) %>"
                           maxlength="100" required>
                </td>

                <td>
                    <input form="edit-<%= id %>"
                           name="designation"
                           value="<%= escape(employee.get("designation")) %>"
                           maxlength="100" required>
                </td>

                <td>
                    <form id="edit-<%= id %>" method="post">
                        <input type="hidden" name="id"
                               value="<%= id %>">
                        <input type="hidden" name="action"
                               value="update">
                        <button type="submit">Save</button>
                    </form>

                    <form method="post"
                          onsubmit="return confirm('Delete employee?')">

                        <input type="hidden" name="id"
                               value="<%= id %>">
                        <input type="hidden" name="action"
                               value="delete">
                        <button class="danger">Delete</button>

                    </form>
                </td>

            </tr>

            <% } %>

            </tbody>
        </table>

        </div>

    </section>

    <section>
        <h2>Application Health</h2>

        <a href="<%= request.getContextPath() %>/health/live">
            Liveness Check
        </a>

        &nbsp; | &nbsp;

        <a href="<%= request.getContextPath() %>/health/ready">
            Readiness Check
        </a>
    </section>

</main>

<footer>
    GCP Compute Engine | Apache Tomcat | Java | MySQL
</footer>

</body>
</html>
