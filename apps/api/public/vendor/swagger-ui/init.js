// Boots Swagger UI on /admin/api. The spec URL comes from the page (data-spec).
(function () {
  var el = document.getElementById('swagger');
  if (!el || !window.SwaggerUIBundle) return;
  window.SwaggerUIBundle({
    url: el.dataset.spec,
    domNode: el,
    deepLinking: true,
    persistAuthorization: true,
    tryItOutEnabled: false,
    displayRequestDuration: true,
    docExpansion: 'list',
    filter: true,
  });
})();
