# Contributing to Vehicle Licensing API

Thank you for your interest in contributing to the Vehicle Licensing API! This document provides guidelines for contributing to this project.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Process](#development-process)
- [Coding Standards](#coding-standards)
- [Testing Guidelines](#testing-guidelines)
- [Submitting Changes](#submitting-changes)
- [Reporting Issues](#reporting-issues)

## Code of Conduct

This project adheres to a code of conduct. By participating, you are expected to uphold this code. Please report unacceptable behavior to the project maintainers.

### Our Pledge

- Be respectful and inclusive
- Be collaborative and constructive
- Focus on what is best for the community
- Show empathy towards other community members

## Getting Started

### Prerequisites

- R (>= 4.0.0)
- MySQL Server (>= 8.0)
- Git
- Basic knowledge of R and REST APIs

### Setting up Development Environment

1. **Fork the repository**
   ```bash
   # Click "Fork" on GitHub, then clone your fork
   git clone https://github.com/YOUR_USERNAME/API_to_CLMS_Vehicles.git
   cd API_to_CLMS_Vehicles
   ```

2. **Set up upstream remote**
   ```bash
   git remote add upstream https://github.com/aimablos/API_to_CLMS_Vehicles.git
   ```

3. **Install dependencies**
   ```bash
   Rscript init.R
   ```

4. **Configure development database**
   ```bash
   cp .env.example .env
   # Edit .env with your development database credentials
   ```

5. **Test the setup**
   ```bash
   Rscript start_server.r
   # Visit http://localhost:8000/health to verify
   ```

## Development Process

### Workflow

1. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

2. **Make your changes**
   - Write code following our coding standards
   - Add tests if applicable
   - Update documentation

3. **Test your changes**
   ```bash
   # Test API endpoints
   Rscript -e "source('r_api_server.r')"
   
   # Test specific functionality
   curl http://localhost:8000/health
   ```

4. **Commit your changes**
   ```bash
   git add .
   git commit -m "feat: add new vehicle filtering option"
   ```

5. **Push and create PR**
   ```bash
   git push origin feature/your-feature-name
   # Then create a Pull Request on GitHub
   ```

### Branch Naming Convention

- `feature/description` - New features
- `fix/description` - Bug fixes
- `docs/description` - Documentation updates
- `refactor/description` - Code refactoring
- `test/description` - Test additions/updates

## Coding Standards

### R Code Style

Follow these conventions for R code:

```r
# Function names: camelCase
getUserVehicles <- function(userId) {
    # Function body
}

# Variable names: snake_case
user_vehicles <- getUserVehicles(123)

# Constants: UPPER_CASE
MAX_VEHICLES_PER_PAGE <- 100

# Indentation: 2 spaces (no tabs)
if (condition) {
  doSomething()
}

# Line length: max 80 characters
very_long_function_name <- function(param1, param2, 
                                   param3, param4) {
  # Function body
}
```

### API Endpoint Conventions

```r
# Plumber annotations should be clearly documented
#* Get vehicle by ID
#* @param id:int Vehicle ID
#* @get /api/vehicles/<id>
#* @response 200 Vehicle object
#* @response 404 Vehicle not found
function(id) {
    # Implementation
}

# Error handling should be consistent
tryCatch({
    result <- performOperation()
    return(result)
}, error = function(e) {
    return(list(error = e$message))
})
```

### Database Operations

```r
# Always use parameterized queries
safe_query <- function(query, params = list()) {
    # Implementation with parameter binding
}

# Example usage
vehicles <- safe_query(
    "SELECT * FROM vehicles WHERE make = ? AND year >= ?",
    list("TOYOTA", 2020)
)
```

## Testing Guidelines

### Manual Testing

1. **API Endpoints Testing**
   ```bash
   # Health check
   curl http://localhost:8000/health
   
   # CRUD operations
   curl http://localhost:8000/api/vehicles
   curl -X POST http://localhost:8000/api/vehicles -H "Content-Type: application/json" -d '{"license_title":"Test",...}'
   ```

2. **Database Testing**
   ```bash
   # Verify database connections
   mysql -u your_user -p -e "SELECT COUNT(*) FROM vehicles;"
   ```

### Test Coverage

Ensure your changes cover:
- ✅ Happy path scenarios
- ✅ Error conditions
- ✅ Edge cases
- ✅ Input validation
- ✅ Database operations

### Integration Testing

Test with the complete stack:
1. Start the API server
2. Test all modified endpoints
3. Verify database state changes
4. Check system service functionality

## Submitting Changes

### Pull Request Guidelines

#### PR Title Format
- `feat: description` - New features
- `fix: description` - Bug fixes
- `docs: description` - Documentation
- `refactor: description` - Code improvements
- `test: description` - Testing improvements

#### PR Description Template
```markdown
## Description
Brief description of changes made.

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Performance improvement
- [ ] Code refactoring

## Testing
- [ ] Tested locally
- [ ] Added tests for new functionality
- [ ] All existing tests pass
- [ ] API endpoints work correctly

## Database Changes
- [ ] No database changes
- [ ] Schema changes included
- [ ] Migration script provided

## Documentation
- [ ] Updated README.md
- [ ] Updated API documentation
- [ ] Added code comments

## Screenshots (if applicable)
Add screenshots of new functionality or UI changes.

## Checklist
- [ ] Code follows project coding standards
- [ ] Self-review completed
- [ ] Changes are well documented
- [ ] No breaking changes (or clearly documented)
```

### Review Process

1. **Automated Checks**
   - GitHub Actions CI/CD pipeline runs
   - R syntax validation
   - Security scanning

2. **Manual Review**
   - Code quality assessment
   - Functionality verification
   - Documentation review

3. **Approval and Merge**
   - At least one maintainer approval required
   - All CI checks must pass
   - No merge conflicts

## Reporting Issues

### Bug Reports

Use the bug report template:

```markdown
**Bug Description**
Clear description of the bug.

**To Reproduce**
Steps to reproduce the behavior:
1. Go to '...'
2. Click on '....'
3. Scroll down to '....'
4. See error

**Expected Behavior**
What you expected to happen.

**Actual Behavior**
What actually happened.

**Environment**
- OS: [e.g. Ubuntu 20.04]
- R Version: [e.g. 4.2.0]
- Browser: [e.g. Chrome 91]

**Additional Context**
Add any other context, screenshots, or logs.
```

### Feature Requests

Use the feature request template:

```markdown
**Feature Description**
Clear description of the feature you'd like to see.

**Use Case**
Explain the problem this feature would solve.

**Proposed Solution**
Describe how you envision this feature working.

**Alternatives Considered**
Any alternative solutions you've considered.

**Additional Context**
Any other context, mockups, or examples.
```

### Security Issues

For security-related issues:
- **DO NOT** create a public issue
- Email maintainers directly
- Provide clear description and reproduction steps
- Allow time for investigation before public disclosure

## Development Guidelines

### Adding New Endpoints

1. **Define the endpoint** in `r_api_server.r`
   ```r
   #* New endpoint description
   #* @param param1 Parameter description
   #* @get /api/new-endpoint
   function(param1) {
       # Implementation
   }
   ```

2. **Add input validation**
   ```r
   if (is.null(param1) || param1 == "") {
       return(list(error = "Parameter param1 is required"))
   }
   ```

3. **Update documentation**
   - Add to API_REFERENCE.md
   - Update README.md if necessary
   - Add usage examples

4. **Test thoroughly**
   - Manual testing
   - Edge cases
   - Error scenarios

### Database Schema Changes

1. **Create migration script**
   ```sql
   -- Add new column
   ALTER TABLE vehicles ADD COLUMN new_field VARCHAR(255);
   
   -- Add index if needed
   CREATE INDEX idx_new_field ON vehicles(new_field);
   ```

2. **Update documentation**
   - Update database schema in README.md
   - Document the change in DEPLOYMENT.md

3. **Backward compatibility**
   - Ensure existing functionality still works
   - Provide migration instructions

### Performance Considerations

- **Database queries**: Use indexes, limit result sets
- **Memory usage**: Avoid loading large datasets into memory
- **Response times**: Keep API responses under 2 seconds
- **Caching**: Implement caching where appropriate

## Community

### Communication

- **Issues**: Use GitHub issues for bug reports and feature requests
- **Discussions**: Use GitHub discussions for general questions
- **Email**: Contact maintainers for security issues

### Recognition

Contributors will be recognized in:
- README.md contributors section
- Release notes
- GitHub contributors list

## License

By contributing to this project, you agree that your contributions will be licensed under the same license as the project (MIT License).

---

Thank you for contributing to the Vehicle Licensing API! Your efforts help make this project better for everyone.