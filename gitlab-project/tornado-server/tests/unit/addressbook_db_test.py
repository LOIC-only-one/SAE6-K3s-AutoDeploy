# Copyright (c) 2020. All rights reserved.

from abc import ABCMeta, abstractmethod
import pytest
from io import StringIO
import os
import tempfile
from typing import Dict
import yaml

from addrservice.database.addressbook_db import (
    AbstractAddressBookDB, InMemoryAddressBookDB, FilesystemAddressBookDB
)
from addrservice.database.db_engines import create_addressbook_db
from addrservice.datamodel import AddressEntry

from data import address_data_suite


class TestAbstractAddressBookDB:
    def read_config(self, txt: str) -> Dict:
        with StringIO(txt) as f:
            cfg = yaml.load(f.read(), Loader=yaml.SafeLoader)
        return cfg

    def test_in_memory_db_config(self):
        cfg = self.read_config('''
addr-db:
  memory: null
        ''')

        assert 'memory' in cfg['addr-db']
        db = create_addressbook_db(cfg['addr-db'])
        assert type(db) == InMemoryAddressBookDB

    def test_file_system_db_config(self):
        cfg = self.read_config('''
addr-db:
  fs: /tmp
        ''')

        assert 'fs' in cfg['addr-db']
        db = create_addressbook_db(cfg['addr-db'])
        assert type(db) == FilesystemAddressBookDB
        assert db.store == '/tmp'

@pytest.mark.asyncio
class AbstractAddressBookDBTestCase(metaclass=ABCMeta):
    @pytest.fixture(autouse=True)
    def setup_method(self) -> None:
        self.address_data = {
            k: AddressEntry.from_api_dm(v)
            for k, v in address_data_suite().items()
        }
        self.addr_db = self.make_addr_db()

    @abstractmethod
    def make_addr_db(self) -> AbstractAddressBookDB:
        raise NotImplementedError()

    @abstractmethod
    def addr_count(self) -> int:
        raise NotImplementedError()

    async def test_crud_lifecycle(self) -> None:
        # Nothing in the database
        for nickname in self.address_data:
            with pytest.raises(KeyError):
                await self.addr_db.read_address(nickname)

        # Create then Read, again Create(fail)
        for nickname, addr in self.address_data.items():
            await self.addr_db.create_address(addr, nickname)
            await self.addr_db.read_address(nickname)
            with pytest.raises(KeyError):
                await self.addr_db.create_address(addr, nickname)

        assert self.addr_count() == 2

        # First data in test set
        first_nickname = list(self.address_data.keys())[0]
        first_addr = self.address_data[first_nickname]

        # Update
        await self.addr_db.update_address(first_nickname, first_addr)
        with pytest.raises(KeyError):
            await self.addr_db.update_address('does not exist', first_addr)

        # Create without giving nickname
        new_nickname = await self.addr_db.create_address(addr)
        assert new_nickname is not None
        assert self.addr_count() == 3

        # Get All Addresses
        addresses = {}
        async for nickname, addr in self.addr_db.read_all_addresses():
            addresses[nickname] = addr

        assert len(addresses) == 3

        # Delete then Read, and the again Delete
        for nickname in self.address_data:
            await self.addr_db.delete_address(nickname)
            with pytest.raises(KeyError):
                await self.addr_db.read_address(nickname)
            with pytest.raises(KeyError):
                await self.addr_db.delete_address(nickname)

        assert self.addr_count() == 1

        await self.addr_db.delete_address(new_nickname)
        assert self.addr_count() == 0


class TestInMemoryAddressBookDB(AbstractAddressBookDBTestCase):
    def make_addr_db(self) -> AbstractAddressBookDB:
        self.mem_db = InMemoryAddressBookDB()
        return self.mem_db

    def addr_count(self) -> int:
        return len(self.mem_db.db)


class TestFilesystemAddressBookDB(AbstractAddressBookDBTestCase):
    def make_addr_db(self) -> AbstractAddressBookDB:
        self.tmp_dir = tempfile.TemporaryDirectory(prefix='addrbook-fsdb')
        self.store_dir = self.tmp_dir.name
        self.fs_db = FilesystemAddressBookDB(self.store_dir)
        return self.fs_db

    def addr_count(self) -> int:
        return len([
            name for name in os.listdir(self.store_dir)
            if os.path.isfile(os.path.join(self.store_dir, name))
        ])
        return len(self.addr_db.db)

    def teardown_method(self):
        self.tmp_dir.cleanup()

    async def test_db_creation(self):
        with tempfile.TemporaryDirectory(prefix='addrbook-fsdb') as tempdir:
            store_dir = os.path.join(tempdir, 'abc')
            FilesystemAddressBookDB(store_dir)
            tmpfilename = os.path.join(tempdir, 'xyz.txt')
            with open(tmpfilename, 'w') as f:
                f.write('this is a file and not a dir')
            with pytest.raises(ValueError):
                FilesystemAddressBookDB(tmpfilename)
