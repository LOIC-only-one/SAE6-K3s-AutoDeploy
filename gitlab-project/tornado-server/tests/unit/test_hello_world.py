import pytest
from tornado.testing import AsyncHTTPTestCase
from tornado.web import Application, RequestHandler

class HelloWorldHandler(RequestHandler):
    def get(self):
        self.write("Hello, World!")

class HelloWorldTest(AsyncHTTPTestCase):
    def get_app(self):
        return Application([(r"/", HelloWorldHandler)])

    def test_hello_world(self):
        response = self.fetch("/")
        self.assertEqual(response.body.decode(), "Hello, World!")

if __name__ == "__main__":
    pytest.main()