# Copyright (c) 2020. All rights reserved.

import pytest
from io import StringIO
import logging
import logging.config
import yaml

from addrservice import LOGGER_NAME
from addrservice.datamodel import AddressEntry
from addrservice.service import AddressBookService
from data import address_data_suite

IN_MEMORY_CFG_TXT = '''
service:
  name: Address Book Test

addr-db:
  memory: null

logging:
  version: 1
  root:
    level: ERROR
'''

with StringIO(IN_MEMORY_CFG_TXT) as f:
    TEST_CONFIG = yaml.load(f.read(), Loader=yaml.SafeLoader)


@pytest.mark.asyncio
class TestAddressBookServiceWithInMemoryDB:
    @pytest.fixture(autouse=True)
    async def setup_method(self):
        logging.config.dictConfig(TEST_CONFIG['logging'])
        logger = logging.getLogger(LOGGER_NAME)

        self.service = AddressBookService(
            config=TEST_CONFIG,
            logger=logger
        )
        self.service.start()

        self.address_data = address_data_suite()
        for nickname, val in self.address_data.items():
            addr = AddressEntry.from_api_dm(val)
            await self.service.addr_db.create_address(addr, nickname)
        
        yield
        
        self.service.stop()

    async def test_get_address(self) -> None:
        for nickname, addr in self.address_data.items():
            value = await self.service.get_address(nickname)
            assert addr == value

    async def test_get_all_addresses(self) -> None:
        all_addr = {}
        async for nickname, addr in self.service.get_all_addresses():
            all_addr[nickname] = addr
        assert len(all_addr) == 2

    async def test_crud_address(self) -> None:
        nicknames = list(self.address_data.keys())
        assert len(nicknames) >= 2

        addr0 = self.address_data[nicknames[0]]
        key = await self.service.create_address(addr0)
        val = await self.service.get_address(key)
        assert addr0 == val

        addr1 = self.address_data[nicknames[1]]
        await self.service.update_address(key, addr1)
        val = await self.service.get_address(key)
        assert addr1 == val

        await self.service.delete_address(key)

        with pytest.raises(KeyError):
            await self.service.get_address(key)
